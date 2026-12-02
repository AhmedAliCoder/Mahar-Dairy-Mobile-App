import os
from pathlib import Path
from urllib.parse import urlparse

from fastapi import FastAPI, HTTPException, Depends
from pydantic import BaseModel
from sqlalchemy import create_engine, Column, Integer, String, Float, Boolean
from sqlalchemy.orm import sessionmaker, declarative_base, Session
import joblib
import pandas as pd
from sklearn.ensemble import RandomForestRegressor

# ==========================================
# 1. PostgreSQL Database Configuration
# ==========================================
DATABASE_URL = os.environ.get("AI_DATABASE_URL") or os.environ.get("DATABASE_URL")
if not DATABASE_URL:
    raise RuntimeError("Set AI_DATABASE_URL in the environment before starting this legacy service.")
if urlparse(DATABASE_URL).hostname not in {"localhost", "127.0.0.1", "::1"}:
    raise RuntimeError("AI_DATABASE_URL must point to local PostgreSQL.")

engine = create_engine(DATABASE_URL)
SessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
Base = declarative_base()

# ==========================================
# 2. Database Models (Tables)
# ==========================================
class CattleListing(Base):
    __tablename__ = "cattle_listings"

    id = Column(Integer, primary_key=True, index=True)
    animal_type = Column(String)
    breed = Column(String)
    age_years = Column(Float)
    weight_kg = Column(Float)
    location = Column(String)
    health_condition = Column(String)
    predicted_price = Column(Float)
    base_price = Column(Float)
    is_sold = Column(Boolean, default=False)
    final_sold_price = Column(Float, nullable=True)

Base.metadata.create_all(bind=engine)

# ==========================================
# 3. Load Trained AI Models
# ==========================================
MODEL_DIR = Path(
    os.environ.get("AI_MODEL_DIRECTORY") or Path(__file__).resolve().parent
).resolve()
try:
    health_model = joblib.load(MODEL_DIR / 'health_model.pkl')
    price_model = joblib.load(MODEL_DIR / 'price_model.pkl')
    label_encoders = joblib.load(MODEL_DIR / 'label_encoders.pkl')
except Exception as error:
    raise RuntimeError(f"Unable to load trained models from '{MODEL_DIR}'.") from error

# ==========================================
# 4. FastAPI Setup & Schemas
# ==========================================
app = FastAPI(title="Online Cattle Mandi API")

def get_db():
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()

class CattleInput(BaseModel):
    animal_type: str
    breed: str
    age_years: float
    weight_kg: float
    location: str

class SoldInput(BaseModel):
    cattle_id: int
    final_price: float

# ==========================================
# 5. Predict & List Endpoint
# ==========================================
@app.post("/predict_and_list/")
def predict_and_list_cattle(data: CattleInput, db: Session = Depends(get_db)):
    try:
        animal_encoded = label_encoders['Animal_Type'].transform([data.animal_type])[0]
        breed_encoded = label_encoders['Breed'].transform([data.breed])[0]
        location_encoded = label_encoders['Location'].transform([data.location])[0]
        
        # Predict Health
        health_features = pd.DataFrame([[animal_encoded, breed_encoded, data.age_years, data.weight_kg, location_encoded]], 
                                       columns=['Animal_Type', 'Breed', 'Age_Years', 'Weight_Kg', 'Location'])
        health_pred_encoded = health_model.predict(health_features)[0]
        health_pred_text = label_encoders['Health_Condition'].inverse_transform([health_pred_encoded])[0]
        
        # Predict Price
        price_features = pd.DataFrame([[animal_encoded, breed_encoded, data.age_years, data.weight_kg, location_encoded, health_pred_encoded]], 
                                      columns=['Animal_Type', 'Breed', 'Age_Years', 'Weight_Kg', 'Location', 'Health_Condition_Encoded'])
        predicted_price = price_model.predict(price_features)[0]

        final_price = float(round(predicted_price, 2))
        final_health = str(health_pred_text)

        # Save to DB
        new_cattle = CattleListing(
            animal_type=data.animal_type,
            breed=data.breed,
            age_years=float(data.age_years),
            weight_kg=float(data.weight_kg),
            location=data.location,
            health_condition=final_health,
            predicted_price=final_price,
            base_price=final_price
        )
        db.add(new_cattle)
        db.commit()
        db.refresh(new_cattle)

        return {
            "status": "success",
            "message": "Cattle added successfully to database",
            "cattle_id": new_cattle.id,
            "predicted_health": final_health,
            "estimated_price_pkr": final_price
        }
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

# ==========================================
# 6. Mark Sold Endpoint
# ==========================================
@app.post("/mark_sold/")
def mark_cattle_sold(data: SoldInput, db: Session = Depends(get_db)):
    try:
        cattle = db.query(CattleListing).filter(CattleListing.id == data.cattle_id).first()
        if not cattle:
            raise HTTPException(status_code=404, detail="Cattle not found")
        
        cattle.is_sold = True
        cattle.final_sold_price = float(data.final_price)
        db.commit()
        
        return {"status": "success", "message": f"Cattle ID {data.cattle_id} marked as sold for PKR {data.final_price}"}
    except Exception as e:
        raise HTTPException(status_code=400, detail=str(e))

# ==========================================
# 7. Auto-Retrain Model Endpoint
# ==========================================
@app.post("/retrain_model/")
def retrain_price_model(db: Session = Depends(get_db)):
    try:
        sold_cattles = db.query(CattleListing).filter(CattleListing.is_sold == True).all()

        if not sold_cattles:
            return {"status": "info", "message": "No new sold records found for retraining."}

        new_data = []
        for cattle in sold_cattles:
            animal_enc = label_encoders['Animal_Type'].transform([cattle.animal_type])[0]
            breed_enc = label_encoders['Breed'].transform([cattle.breed])[0]
            loc_enc = label_encoders['Location'].transform([cattle.location])[0]
            health_enc = label_encoders['Health_Condition'].transform([cattle.health_condition])[0]
            new_data.append([animal_enc, breed_enc, cattle.age_years, cattle.weight_kg, loc_enc, health_enc, cattle.final_sold_price])

        new_df = pd.DataFrame(new_data, columns=['Animal_Type', 'Breed', 'Age_Years', 'Weight_Kg', 'Location', 'Health_Condition_Encoded', 'Price_PKR'])

        old_df = pd.read_excel('livestock_price_dataset_v2.xlsx')
        for col in ['Animal_Type', 'Breed', 'Location']:
            old_df[col] = label_encoders[col].transform(old_df[col])
        old_df['Health_Condition_Encoded'] = label_encoders['Health_Condition'].transform(old_df['Health_Condition'])

        X_old = old_df[['Animal_Type', 'Breed', 'Age_Years', 'Weight_Kg', 'Location', 'Health_Condition_Encoded']]
        y_old = old_df['Price_PKR']
        
        X_new = new_df[['Animal_Type', 'Breed', 'Age_Years', 'Weight_Kg', 'Location', 'Health_Condition_Encoded']]
        y_new = new_df['Price_PKR']

        X_combined = pd.concat([X_old, X_new], ignore_index=True)
        y_combined = pd.concat([y_old, y_new], ignore_index=True)

        global price_model
        price_model = RandomForestRegressor(n_estimators=30, max_depth=2, random_state=42)
        price_model.fit(X_combined, y_combined)

        joblib.dump(price_model, 'price_model.pkl')

        return {
            "status": "success",
            "message": f"Model successfully retrained with {len(sold_cattles)} new market records!",
            "total_training_records": len(X_combined)
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
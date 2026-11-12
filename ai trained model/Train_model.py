import pandas as pd
from sklearn.model_selection import train_test_split
from sklearn.preprocessing import LabelEncoder
from sklearn.ensemble import RandomForestRegressor, RandomForestClassifier
from sklearn.metrics import mean_absolute_error, accuracy_score, r2_score, mean_absolute_percentage_error
import joblib

# 1. Dataset Load Karein
df = pd.read_excel('livestock_price_dataset_v2.xlsx')

# 2. Data Preprocessing
label_encoders = {}
categorical_cols = ['Animal_Type', 'Breed', 'Occasion', 'Location']

for col in categorical_cols:
    le = LabelEncoder()
    df[col] = le.fit_transform(df[col])
    label_encoders[col] = le

health_le = LabelEncoder()
df['Health_Condition_Encoded'] = health_le.fit_transform(df['Health_Condition'])
label_encoders['Health_Condition'] = health_le

# 3. Features (X) aur Target (y)
X_health = df[['Animal_Type', 'Breed', 'Age_Years', 'Weight_Kg', 'Location']]
y_health = df['Health_Condition_Encoded']

X_price = df[['Animal_Type', 'Breed', 'Age_Years', 'Weight_Kg', 'Location', 'Health_Condition_Encoded']]
y_price = df['Price_PKR']

# 4. Train-Test Split
X_train_h, X_test_h, y_train_h, y_test_h = train_test_split(X_health, y_health, test_size=0.2, random_state=42)
X_train_p, X_test_p, y_train_p, y_test_p = train_test_split(X_price, y_price, test_size=0.2, random_state=42)

print("\n==========================================")
print(" MODEL 1: Health Prediction (Classification)")
print("==========================================")
health_model = RandomForestClassifier(n_estimators=100, random_state=42)
health_model.fit(X_train_h, y_train_h)

health_preds = health_model.predict(X_test_h)
health_acc = accuracy_score(y_test_h, health_preds)
print(f"-> Health Model Accuracy: {health_acc * 100:.2f}%\n")

print("==========================================")
print(" MODEL 2: Price Prediction (Regression)")
print("==========================================")
price_model = RandomForestRegressor(n_estimators=30, max_depth=2, random_state=42)
price_model.fit(X_train_p, y_train_p)

price_preds = price_model.predict(X_test_p)
price_mae = mean_absolute_error(y_test_p, price_preds)

price_r2 = r2_score(y_test_p, price_preds)
price_mape = mean_absolute_percentage_error(y_test_p, price_preds)
price_accuracy = 100 - (price_mape * 100)

print(f"-> Price Model Mean Absolute Error: PKR {price_mae:.2f}")
print(f"-> Price Model R-squared Score: {price_r2 * 100:.2f}%")
print(f"-> Price Model Error Percentage (MAPE): {price_mape * 100:.2f}%")
print(f"-> Price Model Estimated Accuracy: {price_accuracy:.2f}%\n")

# ==========================================
# 5. Models ko Save Karein
# ==========================================
joblib.dump(health_model, 'health_model.pkl')
joblib.dump(price_model, 'price_model.pkl')
joblib.dump(label_encoders, 'label_encoders.pkl')
print("✅ Dono Models aur Encoders successfully save ho gaye hain!\n")
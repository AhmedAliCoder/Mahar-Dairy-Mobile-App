import json
import sys
from difflib import get_close_matches

import joblib
import pandas as pd

MODEL_DIR = __file__.resolve().parent


def load_model_bundle():
    health_model = joblib.load(f"{MODEL_DIR}/health_model.pkl")
    price_model = joblib.load(f"{MODEL_DIR}/price_model.pkl")
    label_encoders = joblib.load(f"{MODEL_DIR}/label_encoders.pkl")
    return health_model, price_model, label_encoders


def normalize_value(value):
    return str(value).strip() if value is not None else ""


def encode_or_match(encoder, value, label):
    candidate = normalize_value(value)
    if not candidate:
        raise ValueError(f"Missing required value for {label}.")

    known = [str(item) for item in encoder.classes_]
    lowered = {item.lower(): item for item in known}
    if candidate.lower() in lowered:
        return encoder.transform([lowered[candidate.lower()]])[0]

    close_match = get_close_matches(candidate.lower(), [item.lower() for item in known], n=1)
    if close_match:
        match_value = next(item for item in known if item.lower() == close_match[0])
        return encoder.transform([match_value])[0]

    raise ValueError(f"Unsupported {label} value '{candidate}'.")


def predict(payload):
    animal_type = normalize_value(payload.get('animalType') or payload.get('animal_type'))
    breed = normalize_value(payload.get('breed'))
    age_years = float(payload.get('ageYears') or payload.get('age_years') or payload.get('age') or payload.get('age_value') or 0)
    weight_kg = float(payload.get('weightKg') or payload.get('weight_kg') or payload.get('weight') or payload.get('weight_value') or 0)
    location = normalize_value(payload.get('city') or payload.get('location') or payload.get('area'))
    health_hint = normalize_value(payload.get('health') or payload.get('healthCondition'))

    if not animal_type or not breed or not location:
        raise ValueError('Animal type, breed, and location are required for prediction.')

    health_model, price_model, label_encoders = load_model_bundle()

    animal_encoded = encode_or_match(label_encoders['Animal_Type'], animal_type, 'animal type')
    breed_encoded = encode_or_match(label_encoders['Breed'], breed, 'breed')
    location_encoded = encode_or_match(label_encoders['Location'], location, 'location')

    health_features = pd.DataFrame(
        [[animal_encoded, breed_encoded, age_years, weight_kg, location_encoded]],
        columns=['Animal_Type', 'Breed', 'Age_Years', 'Weight_Kg', 'Location'],
    )
    health_pred_encoded = health_model.predict(health_features)[0]
    health_pred_text = str(label_encoders['Health_Condition'].inverse_transform([health_pred_encoded])[0])

    price_features = pd.DataFrame(
        [[animal_encoded, breed_encoded, age_years, weight_kg, location_encoded, health_pred_encoded]],
        columns=['Animal_Type', 'Breed', 'Age_Years', 'Weight_Kg', 'Location', 'Health_Condition_Encoded'],
    )
    estimated_price = float(price_model.predict(price_features)[0])

    return {
        'predicted_health': health_pred_text,
        'estimated_price_pkr': round(float(estimated_price), 2),
        'health_hint': health_hint,
    }


def main():
    raw = sys.argv[1] if len(sys.argv) > 1 else sys.stdin.read()
    payload = json.loads(raw)
    result = predict(payload)
    print(json.dumps(result))


if __name__ == '__main__':
    try:
        main()
    except Exception as exc:
        print(json.dumps({'error': str(exc)}))
        raise SystemExit(1)

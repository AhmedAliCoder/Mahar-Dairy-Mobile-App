import json
import math
import os
import re
import sys
from pathlib import Path

import joblib
import pandas as pd


MODEL_DIR = Path(
    os.environ.get("AI_MODEL_DIRECTORY") or Path(__file__).resolve().parent
).resolve()
MODEL_VERSION = "livestock-price-rf-1a75c66"


def _required_text(payload, *keys):
    for key in keys:
        value = payload.get(key)
        if value is not None and str(value).strip():
            return str(value).strip()
    raise ValueError(f"{keys[0]} is required.")


def _number(value, label, *, allow_zero=False):
    match = re.fullmatch(
        r"\s*([\d,]+(?:\.\d+)?)\s*([a-zA-Z]*)\s*",
        str(value or ""),
    )
    if not match:
        raise ValueError(f"{label} must be a valid number.")
    number = float(match.group(1).replace(",", ""))
    unit = match.group(2).lower()
    if label == "age":
        if unit in {"month", "months", "mo", "mos"}:
            number /= 12
        elif unit not in {"", "year", "years", "yr", "yrs"}:
            raise ValueError("Age must be provided in years or months.")
    elif unit not in {"", "kg", "kgs", "kilogram", "kilograms"}:
        raise ValueError("Weight must be provided in kilograms.")
    if not math.isfinite(number) or number < 0 or (not allow_zero and number == 0):
        raise ValueError(f"{label} must be a valid positive number.")
    return number


def _encode(encoder, value, label):
    candidate = str(value).strip()
    classes = [str(item) for item in encoder.classes_]
    matches = [item for item in classes if item.casefold() == candidate.casefold()]
    if not matches and label == "location":
        matches = [
            item for item in classes
            if item.casefold().startswith(f"{candidate.casefold()} ")
        ]
    if len(matches) != 1:
        raise ValueError(
            f"Unsupported {label} '{candidate}'. Supported values: {', '.join(classes)}."
        )
    return encoder.transform([matches[0]])[0]


def predict(payload):
    if not isinstance(payload, dict):
        raise ValueError("Prediction input must be a JSON object.")

    animal_type = _required_text(payload, "animalType", "animal_type")
    breed = _required_text(payload, "breed")
    age = _number(
        payload.get("ageYears", payload.get("age_years", payload.get("age"))),
        "age",
        allow_zero=True,
    )
    weight = _number(
        payload.get("weightKg", payload.get("weight_kg", payload.get("weight"))),
        "weight",
    )
    location = _required_text(payload, "location", "city", "area")
    request_id = str(payload.get("requestId") or "unspecified")[:100]
    print(
        json.dumps({
            "event": "price_prediction_input",
            "requestId": request_id,
            "animalType": animal_type,
            "breed": breed,
            "ageYears": age,
            "weightKg": weight,
            "location": location,
        }),
        file=sys.stderr,
    )

    try:
        health_model = joblib.load(MODEL_DIR / "health_model.pkl")
        price_model = joblib.load(MODEL_DIR / "price_model.pkl")
        label_encoders = joblib.load(MODEL_DIR / "label_encoders.pkl")
    except Exception as error:
        raise RuntimeError(
            f"Unable to load trained model artifacts from '{MODEL_DIR}': {error}"
        ) from error

    features = {
        "Animal_Type": _encode(label_encoders["Animal_Type"], animal_type, "animal type"),
        "Breed": _encode(label_encoders["Breed"], breed, "breed"),
        "Age_Years": age,
        "Weight_Kg": weight,
        "Location": _encode(label_encoders["Location"], location, "location"),
    }
    health_frame = pd.DataFrame(
        [[features[name] for name in health_model.feature_names_in_]],
        columns=health_model.feature_names_in_,
    )
    predicted_health = health_model.predict(health_frame)[0]
    price_features = {
        **features,
        "Health_Condition_Encoded": predicted_health,
    }
    price_frame = pd.DataFrame(
        [[price_features[name] for name in price_model.feature_names_in_]],
        columns=price_model.feature_names_in_,
    )
    predicted_price = float(price_model.predict(price_frame)[0])
    if not math.isfinite(predicted_price) or predicted_price <= 0:
        raise ValueError("The model did not return a valid positive price.")

    print(
        json.dumps({
            "event": "price_prediction_result",
            "requestId": request_id,
            "modelVersion": MODEL_VERSION,
            "predictedPrice": round(predicted_price, 2),
        }),
        file=sys.stderr,
    )
    return {
        "predictedPrice": round(predicted_price, 2),
        "modelVersion": MODEL_VERSION,
        "requestId": request_id,
    }


def main():
    try:
        print(json.dumps(predict(json.load(sys.stdin))))
    except ValueError as error:
        print(json.dumps({"code": "invalid_input", "error": str(error)}))
        raise SystemExit(1)
    except Exception as error:
        print(
            json.dumps({
                "event": "price_prediction_error",
                "error": str(error),
            }),
            file=sys.stderr,
        )
        print(json.dumps({
            "code": "model_unavailable",
            "error": "AI price prediction is unavailable.",
        }))
        raise SystemExit(1)


if __name__ == "__main__":
    main()

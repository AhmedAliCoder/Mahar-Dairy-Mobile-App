import hashlib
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
EXPECTED_FEATURES = [
    "Animal_Type",
    "Breed",
    "Age_Years",
    "Weight_Kg",
    "Location",
]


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

    try:
        health_model_path = MODEL_DIR / "health_model.pkl"
        encoder_path = MODEL_DIR / "label_encoders.pkl"
        health_model = joblib.load(health_model_path)
        label_encoders = joblib.load(encoder_path)
    except Exception as error:
        raise RuntimeError(
            f"Unable to load trained health model artifacts from '{MODEL_DIR}': {error}"
        ) from error

    if list(health_model.feature_names_in_) != EXPECTED_FEATURES:
        raise RuntimeError("The saved health model has an unexpected feature contract.")

    features = {
        "Animal_Type": _encode(
            label_encoders["Animal_Type"], animal_type, "animal type"
        ),
        "Breed": _encode(label_encoders["Breed"], breed, "breed"),
        "Age_Years": age,
        "Weight_Kg": weight,
        "Location": _encode(label_encoders["Location"], location, "location"),
    }
    feature_frame = pd.DataFrame(
        [[features[name] for name in health_model.feature_names_in_]],
        columns=health_model.feature_names_in_,
    )
    predicted_class = health_model.predict(feature_frame)[0]
    predicted_health = str(
        label_encoders["Health_Condition"].inverse_transform([predicted_class])[0]
    )

    confidence = None
    if callable(getattr(health_model, "predict_proba", None)):
        class_index = list(health_model.classes_).index(predicted_class)
        confidence = float(health_model.predict_proba(feature_frame)[0][class_index])
        if not math.isfinite(confidence) or not 0 <= confidence <= 1:
            raise RuntimeError("The health model returned an invalid probability.")

    model_version = "livestock-health-rf-" + hashlib.sha256(
        health_model_path.read_bytes() + encoder_path.read_bytes()
    ).hexdigest()[:12]
    return {
        "predictedHealth": predicted_health,
        "confidence": confidence,
        "modelVersion": model_version,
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
                "event": "health_prediction_error",
                "error": str(error),
            }),
            file=sys.stderr,
        )
        print(json.dumps({
            "code": "model_unavailable",
            "error": "AI health prediction is unavailable.",
        }))
        raise SystemExit(1)


if __name__ == "__main__":
    main()

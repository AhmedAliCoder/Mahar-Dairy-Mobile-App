import argparse
from functools import lru_cache
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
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


@lru_cache(maxsize=1)
def _load_models():
    print(
        json.dumps({"event": "price_model_loading", "modelDirectory": str(MODEL_DIR)}),
        file=sys.stderr,
        flush=True,
    )
    try:
        models = (
            joblib.load(MODEL_DIR / "health_model.pkl"),
            joblib.load(MODEL_DIR / "price_model.pkl"),
            joblib.load(MODEL_DIR / "label_encoders.pkl"),
        )
    except Exception as error:
        print(
            json.dumps({
                "event": "price_model_load_error",
                "modelDirectory": str(MODEL_DIR),
                "error": str(error),
            }),
            file=sys.stderr,
            flush=True,
        )
        raise RuntimeError(
            f"Unable to load trained model artifacts from '{MODEL_DIR}': {error}"
        ) from error
    print(
        json.dumps({
            "event": "price_model_loaded",
            "modelDirectory": str(MODEL_DIR),
            "modelVersion": MODEL_VERSION,
        }),
        file=sys.stderr,
        flush=True,
    )
    return models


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

    health_model, price_model, label_encoders = _load_models()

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
    predicted_health_label = label_encoders["Health_Condition"].inverse_transform(
        [predicted_health]
    )[0]
    health_confidence = None
    if hasattr(health_model, "predict_proba"):
        probabilities = health_model.predict_proba(health_frame)[0]
        if len(probabilities) > 0:
            health_confidence = float(max(probabilities))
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
            "predictedHealth": predicted_health_label,
            "confidence": health_confidence,
        }),
        file=sys.stderr,
    )
    return {
        "predictedPrice": round(predicted_price, 2),
        "predictedHealth": predicted_health_label,
        "confidence": health_confidence,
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


class PredictionRequestHandler(BaseHTTPRequestHandler):
    def _send_json(self, status, payload):
        body = json.dumps(payload).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path != "/health":
            self._send_json(404, {"error": "Not found."})
            return
        self._send_json(200, {
            "status": "ok",
            "modelVersion": MODEL_VERSION,
        })

    def do_POST(self):
        if self.path != "/predict":
            self._send_json(404, {"error": "Not found."})
            return

        try:
            content_length = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            self._send_json(400, {"error": "Invalid Content-Length."})
            return
        if content_length <= 0 or content_length > 32 * 1024:
            self._send_json(413, {"error": "Prediction request is too large or empty."})
            return

        request_id = "unspecified"
        try:
            payload = json.loads(self.rfile.read(content_length))
            if isinstance(payload, dict):
                request_id = str(payload.get("requestId") or request_id)[:100]
            print(
                json.dumps({
                    "event": "price_prediction_request_started",
                    "requestId": request_id,
                }),
                file=sys.stderr,
                flush=True,
            )
            result = predict(payload)
        except (UnicodeDecodeError, json.JSONDecodeError) as error:
            self._send_json(400, {
                "code": "invalid_input",
                "error": f"Invalid JSON request: {error}",
            })
            return
        except ValueError as error:
            self._send_json(422, {"code": "invalid_input", "error": str(error)})
            return
        except Exception as error:
            print(
                json.dumps({
                    "event": "price_prediction_error",
                    "requestId": request_id,
                    "error": str(error),
                }),
                file=sys.stderr,
                flush=True,
            )
            self._send_json(503, {
                "code": "model_unavailable",
                "error": "AI price prediction is unavailable.",
            })
            return
        self._send_json(200, result)

    def log_message(self, format_string, *args):
        print(
            json.dumps({
                "event": "price_prediction_http",
                "message": format_string % args,
            }),
            file=sys.stderr,
            flush=True,
        )


def serve(host, port):
    _load_models()
    server = ThreadingHTTPServer((host, port), PredictionRequestHandler)
    print(
        json.dumps({
            "event": "price_prediction_service_started",
            "host": host,
            "port": port,
            "modelVersion": MODEL_VERSION,
        }),
        file=sys.stderr,
        flush=True,
    )
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--serve", action="store_true")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8765)
    arguments = parser.parse_args()
    if arguments.serve:
        serve(arguments.host, arguments.port)
    else:
        main()

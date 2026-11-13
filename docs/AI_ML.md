# Original animal price model integration

The single source of truth is the existing `ai trained model/` project. The
Node API adapter at `ai trained model/predict_price.py` loads these original
artifacts from that same directory:

- `health_model.pkl` — original `RandomForestClassifier` for health.
- `price_model.pkl` — original `RandomForestRegressor` for price.
- `label_encoders.pkl` — original `LabelEncoder` instances, including animal
  type, breed, location, and health. The `Occasion` encoder is present but is
  not a feature in either saved model.
- `livestock_price_dataset_v2.xlsx` — original historical animal records; the
  application reads it for verification only and does not import it into the
  listings database.
- `Train_model.py` and `main.py` — original training and standalone service
  scripts. The standalone service has its own database configuration and is
  not started by the Mahar Dairy API.

The application does not maintain a second copy of the trained artifacts.
The Node API adapters load the original price and health artifacts from this
directory. Do not retrain, overwrite, or replace the originals as part of
application deployment.

## Original dataset inventory and model contract

The workbook has one sheet, `Sheet1`, with **1,500 records** and these columns:
`Animal_ID`, `Animal_Type`, `Breed`, `Age_Years`, `Weight_Kg`,
`Health_Condition`, `Occasion`, `Location`, `Sale_Date`, and `Price_PKR`.
It contains Cow (609), Goat (449), and Buffalo (442); it has no Sheep records.
Its 11 breeds are Azi Kheli, Barbari, Beetal, Cholistani, Dhanni, Kamori,
Kundi, Nili-Ravi, Sahiwal, Teddy, and Thari. It has six locations:
Faisalabad Mandi, Hyderabad Mandi, Karachi Mandi, Lahore Shahpur Kanjra,
Multan Mandi, and Peshawar Mandi. The workbook has no Gender, milk production,
or lactation columns.

`Train_model.py` label-encodes `Animal_Type`, `Breed`, `Occasion`, and
`Location`, and encodes `Health_Condition`. It does not save or use a scaler.
`Occasion` is encoded but is not used as a model feature:

| Saved estimator | Exact ordered input features |
|---|---|
| Health classifier | `Animal_Type`, `Breed`, `Age_Years`, `Weight_Kg`, `Location` |
| Price regressor | `Animal_Type`, `Breed`, `Age_Years`, `Weight_Kg`, `Location`, `Health_Condition_Encoded` |

The health classifier's predicted encoded class feeds the price regressor.
Gender, color, seller-entered health, milk, lactation, and pregnancy are not
accepted model inputs. The app maps age to years and weight to kilograms,
uses the original encoders, and follows each saved estimator's
`feature_names_in_` order. Labels are matched case-insensitively; a unique
trained location prefix such as `Karachi` maps to `Karachi Mandi`.
Unsupported values return no prediction rather than a fabricated estimate.

The original training script defines a seeded 80/20 split. Re-evaluating the
saved estimators on that same holdout gives **41.33% health classification
accuracy**, and for price **PKR 69,047.61 MAE**, **84.98% R-squared**, and
**20.04% MAPE** (about **79.96% estimated accuracy**, using `100% - MAPE`).
These are reproducible project metrics, not an independent evaluation; the
script fits label encoders before splitting.

## API, persistence, and runtime

Authenticated `POST /api/animals/price-prediction` accepts `animalType`,
`breed`, `age`, `weight`, and `location`, and returns the price, model version,
and timestamp. The Flutter Add Animal screen debounces relevant field changes
and shows loading/errors. Listing submission remains available if inference
fails. The server independently predicts on create and saves the result with
that animal ID; the client cannot overwrite it with its preview value.
Seller price and auction starting price remain separate.

Authenticated `POST /api/animals/health-prediction` accepts the same input
fields and runs the existing `health_model.pkl` classifier through
`ai trained model/predict_health.py`. The health model uses the exact ordered
features `Animal_Type`, `Breed`, `Age_Years`, `Weight_Kg`, and `Location`;
the health encoder maps its output to `Excellent`, `Fair`, or `Good`. The
classifier supports `predict_proba`, so the response includes the probability
for its predicted class. This is a model probability, not a calibrated measure
of veterinary certainty. The saved classification, nullable probability,
model version, and prediction timestamp are stored separately from seller
reported `animals.health` in migration 011. Listing creation re-runs both
models server-side; client previews cannot overwrite the stored results.

The health UI labels its result as an AI estimate, keeps it separate from the
seller-reported health field, and notes that it does not replace a veterinary
examination. Unsupported encoder values (including Sheep and breeds or
locations outside the original training encoders) produce an unavailable
prediction; they are not mapped to invented classes. The health estimate does
not prevent listing submission if the model runtime is unavailable.

Admin listings, buyer cards, and animal detail responses read the predictions
from the selected animal row. Moderation and listing edits do not recalculate
or overwrite the stored prediction metadata. Migration 009 adds nullable price
prediction columns with positive-price and all-or-none metadata constraints;
migration 011 adds nullable health prediction columns with probability range
and metadata consistency constraints.

Install dependencies with `python -m pip install -r "ai trained model/requirements.txt"`.
The runtime pins scikit-learn 1.9.1 to match the saved estimators and includes
the Excel reader used by the dataset tests. `AI_PYTHON_EXECUTABLE` can select
the Python executable. `AI_MODEL_DIRECTORY` can select the deployed artifact
directory; it defaults to the original `ai trained model/` directory. Deploy
that directory with the Node API. Do not deploy the historical standalone
database service as a second backend.

The original training and historical standalone service dependencies are listed
in `ai trained model/requirements.txt`. The standalone `main.py` requires its
own `DATABASE_URL` environment variable and is not part of the production
prediction request path.

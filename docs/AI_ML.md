# Animal price prediction

The canonical `server/` API invokes the recovered trained scikit-learn models
in `ai model/`. The inference path uses `health_model.pkl`,
`price_model.pkl`, and `label_encoders.pkl`; it does not use a separate
database or the deprecated `backend/` service.

## Model input contract

The saved models expect these features:

| Model feature | Flutter field | Preprocessing |
|---|---|---|
| `Animal_Type` | Animal type | Case-insensitive match to a trained label |
| `Breed` | Breed | Case-insensitive match to a trained label |
| `Age_Years` | Age (Years) | Numeric years; month units are converted to years |
| `Weight_Kg` | Weight (Kg) | Positive numeric kilograms |
| `Location` | City / Location | Case-insensitive match to a trained location; a unique city prefix is accepted |

The health classifier's predicted class is also supplied to the price regressor
as `Health_Condition_Encoded`. Seller-entered gender, color, health, milk,
lactation, and pregnancy details are not model features and are not passed to
the inference script. The saved type labels do not include Sheep; requests for
unsupported types, breeds, or locations return no prediction rather than an
invented estimate.

The model's trained categories include Cow, Buffalo, and Goat; breeds include
Sahiwal, Nili-Ravi, and Kamori. Its location categories are Faisalabad Mandi,
Hyderabad Mandi, Karachi Mandi, Lahore Shahpur Kanjra, Multan Mandi, and
Peshawar Mandi. This is a model limitation: a seller can still list an animal
when a feature is unsupported or the Python model is unavailable, but the
listing will have no AI estimate.

## API and persistence

`POST /api/animals/price-prediction` requires authentication and accepts
`animalType`, `breed`, `age`, `weight`, and `location`. It returns
`aiPredictedPrice` (PKR), `aiModelVersion`, and `aiPredictionDate`.
The Flutter Add Animal form debounces changes and shows errors/loading state;
prediction failure does not block listing submission.

On listing creation the API runs the model again and saves its result, model
version, and timestamp on that animal. The client cannot set or overwrite the
stored prediction. Migration 009 adds the nullable prediction columns. Listings
without a prediction remain valid. Admin moderation does not modify the stored
fields; list and detail responses read them from the selected animal row.

## Runtime requirements and limitations

Install the matching Python dependencies with
`python -m pip install -r "ai model/requirements.txt"` and configure
`AI_PYTHON_EXECUTABLE` if the Python executable is not on `PATH`.
`AI_MODEL_DIRECTORY` can override the default `ai model` directory. Deploy the
three `.pkl` files and `predict_price.py` with the Node API.

The prediction is an estimate, not a guaranteed sale price. The model's
training data provenance and independent accuracy have not been verified.
Seller asking price and auction starting price remain separate and unchanged.

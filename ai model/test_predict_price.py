import importlib.util
import os
import unittest
from pathlib import Path

import joblib
import pandas as pd


PROJECT_ROOT = Path(__file__).resolve().parents[1]
MODEL_DIRECTORY = Path(
    os.environ.get("AI_MODEL_DIRECTORY") or PROJECT_ROOT / "ai trained model"
)
DATASET_PATH = MODEL_DIRECTORY / "livestock_price_dataset_v2.xlsx"
MODULE_PATH = Path(__file__).with_name("predict_price.py")
SPEC = importlib.util.spec_from_file_location("predict_price", MODULE_PATH)
PREDICTOR = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PREDICTOR)


class OriginalTrainedPriceModelTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.dataset = pd.read_excel(DATASET_PATH)
        cls.health_model = joblib.load(MODEL_DIRECTORY / "health_model.pkl")
        cls.price_model = joblib.load(MODEL_DIRECTORY / "price_model.pkl")
        cls.encoders = joblib.load(MODEL_DIRECTORY / "label_encoders.pkl")

    def _assert_prediction_matches_saved_models(self, animal_type, breed):
        rows = self.dataset[
            (self.dataset["Animal_Type"] == animal_type)
            & (self.dataset["Breed"] == breed)
        ]
        self.assertFalse(rows.empty, f"No original Excel record for {animal_type} {breed}")
        record = rows.iloc[0]
        encoded_features = {
            "Animal_Type": self.encoders["Animal_Type"].transform([record["Animal_Type"]])[0],
            "Breed": self.encoders["Breed"].transform([record["Breed"]])[0],
            "Age_Years": float(record["Age_Years"]),
            "Weight_Kg": float(record["Weight_Kg"]),
            "Location": self.encoders["Location"].transform([record["Location"]])[0],
        }
        health_frame = pd.DataFrame(
            [[encoded_features[name] for name in self.health_model.feature_names_in_]],
            columns=self.health_model.feature_names_in_,
        )
        predicted_health = self.health_model.predict(health_frame)[0]
        price_features = {
            **encoded_features,
            "Health_Condition_Encoded": predicted_health,
        }
        price_frame = pd.DataFrame(
            [[price_features[name] for name in self.price_model.feature_names_in_]],
            columns=self.price_model.feature_names_in_,
        )
        expected_price = round(float(self.price_model.predict(price_frame)[0]), 2)

        result = PREDICTOR.predict({
            "animalType": record["Animal_Type"],
            "breed": record["Breed"],
            "ageYears": record["Age_Years"],
            "weightKg": record["Weight_Kg"],
            "location": record["Location"],
        })

        self.assertGreater(result["predictedPrice"], 0)
        self.assertAlmostEqual(result["predictedPrice"], expected_price, places=2)
        self.assertEqual(result["modelVersion"], PREDICTOR.MODEL_VERSION)
        return record

    def test_inference_loads_the_original_project_artifacts(self):
        self.assertEqual(PREDICTOR.MODEL_DIR.resolve(), MODEL_DIRECTORY.resolve())
        self.assertEqual(
            list(self.health_model.feature_names_in_),
            ["Animal_Type", "Breed", "Age_Years", "Weight_Kg", "Location"],
        )
        self.assertEqual(
            list(self.price_model.feature_names_in_),
            [
                "Animal_Type",
                "Breed",
                "Age_Years",
                "Weight_Kg",
                "Location",
                "Health_Condition_Encoded",
            ],
        )

    def test_sahiwal_cow_nili_ravi_buffalo_and_kamori_goat_from_excel(self):
        for animal_type, breed in (
            ("Cow", "Sahiwal"),
            ("Buffalo", "Nili-Ravi"),
            ("Goat", "Kamori"),
        ):
            with self.subTest(animal_type=animal_type, breed=breed):
                record = self._assert_prediction_matches_saved_models(animal_type, breed)
                print(
                    f"{animal_type} / {breed}: age={record['Age_Years']} years, "
                    f"weight={record['Weight_Kg']} kg, location={record['Location']}"
                )

    def test_every_breed_in_the_original_dataset_is_supported(self):
        breeds = self.dataset[["Animal_Type", "Breed"]].drop_duplicates()
        self.assertEqual(len(breeds), 11)
        for record in breeds.itertuples(index=False):
            with self.subTest(animal_type=record.Animal_Type, breed=record.Breed):
                self._assert_prediction_matches_saved_models(
                    record.Animal_Type,
                    record.Breed,
                )

    def test_sheep_is_rejected_when_it_is_not_in_the_original_dataset(self):
        with self.assertRaisesRegex(ValueError, "Unsupported animal type"):
            PREDICTOR.predict({
                "animalType": "Sheep",
                "breed": "Kamori",
                "ageYears": 2,
                "weightKg": 35,
                "location": "Karachi Mandi",
            })


if __name__ == "__main__":
    unittest.main()

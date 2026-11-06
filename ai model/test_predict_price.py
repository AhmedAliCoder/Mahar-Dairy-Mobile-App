import importlib.util
import unittest
from pathlib import Path


MODULE_PATH = Path(__file__).with_name("predict_price.py")
SPEC = importlib.util.spec_from_file_location("predict_price", MODULE_PATH)
PREDICTOR = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(PREDICTOR)


class TrainedPriceModelTests(unittest.TestCase):
    def test_sahiwal_cow_uses_the_trained_model(self):
        prediction = PREDICTOR.predict({
            "animalType": "Cow",
            "breed": "Sahiwal",
            "age": "3 years",
            "weight": "400 kg",
            "location": "Karachi",
        })
        self.assertGreater(prediction["predictedPrice"], 0)
        self.assertEqual(prediction["modelVersion"], PREDICTOR.MODEL_VERSION)

    def test_nili_ravi_buffalo_uses_the_trained_model(self):
        prediction = PREDICTOR.predict({
            "animalType": "Buffalo",
            "breed": "Nili-Ravi",
            "age": "5",
            "weight": "600",
            "location": "Hyderabad",
        })
        self.assertGreater(prediction["predictedPrice"], 0)

    def test_kamori_goat_uses_the_trained_model(self):
        prediction = PREDICTOR.predict({
            "animalType": "Goat",
            "breed": "Kamori",
            "age": "24 months",
            "weight": "35",
            "location": "Karachi Mandi",
        })
        self.assertGreater(prediction["predictedPrice"], 0)

    def test_untrained_animal_type_is_not_fabricated(self):
        with self.assertRaisesRegex(ValueError, "Unsupported animal type"):
            PREDICTOR.predict({
                "animalType": "Sheep",
                "breed": "Kamori",
                "age": "2",
                "weight": "35",
                "location": "Karachi",
            })


if __name__ == "__main__":
    unittest.main()

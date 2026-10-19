# AI/ML status

No dataset, trained model, preprocessing artifact, training script, or
prediction API was found in this worktree. A repository scan found no model
artifact or CSV training dataset.

## Animal price prediction

Not implemented. Do not display an animal's asking price or starting bid as an
"AI price." A model cannot be responsibly trained or evaluated without a
documented source of representative historical sale-price data and normalized
features.

Before implementation, collect a lawful dataset with source/provenance and
units, remove duplicates, handle missingness/outliers, split train/test data
without leakage, compare a baseline against a documented model, and report
MAE/RMSE/R² where meaningful. Treat any result as an estimate, not a guaranteed
market value.

## Health prediction

Not implemented. Recorded health/vaccination text is not a medical diagnosis.
No health labels or validated feature dataset was found. Do not infer "healthy"
from missing symptoms and do not claim model accuracy.

## Integration

No prediction route, history table, or Flutter API integration exists. Model
training/inference infrastructure and data provenance remain prerequisites.

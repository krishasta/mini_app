"""
training/isolationforest/iforest_train.py
Batch trains Isolation Forest models for all appliance datasets in data/train/.
"""

from pathlib import Path
import pandas as pd
import joblib
from sklearn.ensemble import IsolationForest

# Setup directories relative to project root
PROJECT_ROOT = Path(__file__).resolve().parents[2]
DATA_DIR = PROJECT_ROOT / "data" / "train"
MODEL_DIR = PROJECT_ROOT / "models" / "iforest"
MODEL_DIR.mkdir(parents=True, exist_ok=True)

FEATURES = ["P", "Q1", "I1_mag", "I3_mag", "I5_mag", "I7_mag"]
CONTAMINATION = 0.02  # Expected baseline noise threshold (2%)
N_ESTIMATORS = 150
MIN_ROWS = 15


def train_all_appliances():
    csv_files = sorted(DATA_DIR.glob("*.csv"))

    if not csv_files:
        print(f"No CSV files found in: {DATA_DIR}")
        return

    print("=" * 65)
    print(f"Found {len(csv_files)} datasets. Starting automated batch training...")
    print("=" * 65)

    succeeded = 0
    skipped = 0

    for csv_path in csv_files:
        device_name = csv_path.stem.lower().strip()

        try:
            df = pd.read_csv(csv_path)

            # Ensure all required feature columns exist
            missing_cols = [c for c in FEATURES if c not in df.columns]
            if missing_cols:
                print(f"[-] Skipping '{device_name}': Missing columns {missing_cols}")
                skipped += 1
                continue

            # Convert features to numeric and clean NaN/Inf
            for col in FEATURES:
                df[col] = pd.to_numeric(df[col], errors="coerce")
            X = df[FEATURES].dropna()

            # Ensure enough samples exist
            if len(X) < MIN_ROWS:
                print(f"[-] Skipping '{device_name}': Only {len(X)} rows (minimum is {MIN_ROWS})")
                skipped += 1
                continue

            # Train the device's Isolation Forest
            model = IsolationForest(
                n_estimators=N_ESTIMATORS,
                contamination=CONTAMINATION,
                random_state=42,
            )
            model.fit(X)

            # Save model and metadata matching iforest_predict.py
            model_path = MODEL_DIR / f"{device_name}_ON_iforest.joblib"
            meta_path = MODEL_DIR / f"{device_name}_ON_metadata.joblib"

            joblib.dump(model, model_path)
            joblib.dump({
                "device": device_name,
                "state": "ON",
                "features": FEATURES,
                "samples": len(X),
                "contamination": CONTAMINATION,
            }, meta_path)

            print(f"[+] Trained '{device_name}': {len(X)} samples -> {model_path.name}")
            succeeded += 1

        except Exception as e:
            print(f"[!] Error training '{device_name}': {e}")
            skipped += 1

    print("=" * 65)
    print(f"Batch training finished: {succeeded} succeeded, {skipped} skipped.")
    print(f"Models directory: {MODEL_DIR}")
    print("=" * 65)


if __name__ == "__main__":
    train_all_appliances()
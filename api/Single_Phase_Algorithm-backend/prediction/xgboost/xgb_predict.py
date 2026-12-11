from pathlib import Path

import joblib
import pandas as pd


# =====================================================
# Project Root
# =====================================================

PROJECT_ROOT = Path(__file__).resolve().parents[2]
MODEL_DIR = PROJECT_ROOT / "models" / "xgboost"

MODEL_FILE = MODEL_DIR / "xgboost_model.joblib"
LABEL_ENCODER_FILE = MODEL_DIR / "xgboost_label_encoder.joblib"
FEATURE_FILE = MODEL_DIR / "xgboost_feature_cols.joblib"
METADATA_FILE = MODEL_DIR / "xgboost_metadata.joblib"
CENTROID_FILE = MODEL_DIR / "xgboost_centroids.joblib"


# =====================================================
# Configuration
# =====================================================

# Minimum XGBoost confidence required to accept a class.
UNKNOWN_THRESHOLD = 0.65

# Maximum normalized distance from a trained class centroid.
NOVELTY_MAX_DIST = 5.0

# If another centroid is this much closer (ratio) than the predicted
# class centroid, the centroid class overrides XGBoost.
CENTROID_OVERRIDE_RATIO = 0.75

# Print a one-line explanation of every decision (distances + reason).
# Turn off once everything is behaving.
DEBUG = True

# Filled by every predict_device() call so main.py (or you) can inspect WHY
# a result was accepted / overridden / turned into Unknown.
LAST_DECISION = {}


# =====================================================
# Load Model
# =====================================================

print("Loading XGBoost model...")

model = joblib.load(MODEL_FILE)
label_encoder = joblib.load(LABEL_ENCODER_FILE)
feature_cols = joblib.load(FEATURE_FILE)
metadata = joblib.load(METADATA_FILE)

print("XGBoost model loaded successfully.")
print("Features:", feature_cols)
print("Classes:", list(label_encoder.classes_))
print(f"Training Accuracy: {metadata.get('accuracy', 0) * 100:.2f}%")

CLASS_NAMES = list(label_encoder.classes_)


# =====================================================
# Load Class Centroids
# =====================================================

try:
    centroid_data = joblib.load(CENTROID_FILE)
    CENTROIDS = centroid_data["centroids"]
    FEATURE_STD = centroid_data["std"]
    print("Class centroids loaded successfully.")
except FileNotFoundError:
    print(
        "WARNING: xgboost_centroids.joblib not found. "
        "Novelty/Unknown distance check is disabled."
    )
    CENTROIDS = {}
    FEATURE_STD = {}


# =====================================================
# Validate Feature Configuration
# =====================================================

EXPECTED_FEATURES = ["P", "Q1", "I1_mag", "I3_mag", "I5_mag", "I7_mag"]

if list(feature_cols) != EXPECTED_FEATURES:
    print("\nWARNING: Saved model feature list differs from the expected six-feature configuration.")
    print("Saved features   :", feature_cols)
    print("Expected features:", EXPECTED_FEATURES)


# =====================================================
# Distance Helpers
# =====================================================

def _normalized_distance(values: dict, class_name: str) -> float:
    """Euclidean distance to the class centroid, each feature scaled by
    its training standard deviation."""
    centroid = CENTROIDS.get(class_name)
    if not centroid:
        return float("inf")

    total = 0.0
    for feature in feature_cols:
        std = FEATURE_STD.get(feature) or 1e-6
        diff = (values[feature] - centroid[feature]) / std
        total += diff ** 2
    return total ** 0.5


def _centroid_distances(values: dict) -> dict:
    return {name: _normalized_distance(values, name) for name in CENTROIDS}


def _per_feature_z(values: dict, class_name: str) -> dict:
    """Per-feature z-score vs a class centroid. Shows WHICH feature is
    pushing a sample out of range (e.g. P inflated by background load)."""
    centroid = CENTROIDS.get(class_name)
    if not centroid:
        return {}
    return {
        f: round((values[f] - centroid[f]) / (FEATURE_STD.get(f) or 1e-6), 2)
        for f in feature_cols
    }


# =====================================================
# Predict Device
# =====================================================

def predict_device(reading: dict):
    """
    Predict appliance from a single-appliance feature signature.

    Expected features (appliance's OWN contribution, background removed):
        P, Q1, I1_mag, I3_mag, I5_mag, I7_mag

    Returns:
        prediction, confidence, probability_dict
    """
    global LAST_DECISION

    # ---- extract features -------------------------------------------
    values = {}
    for feature in feature_cols:
        if feature not in reading:
            raise ValueError(f"Missing feature: {feature}")
        values[feature] = reading[feature]

    row = pd.DataFrame([values], columns=feature_cols)
    row = row.apply(pd.to_numeric, errors="coerce")

    if row.isnull().any().any():
        raise ValueError("Invalid or missing numeric feature value")

    # Use the cleaned numeric values for distance maths too.
    values = {f: float(row.iloc[0][f]) for f in feature_cols}

    # ---- XGBoost ----------------------------------------------------
    probabilities = model.predict_proba(row)[0]
    max_index = int(probabilities.argmax())
    confidence = float(probabilities[max_index])
    predicted_class = CLASS_NAMES[max_index]

    probability_dict = {
        CLASS_NAMES[i]: float(p) for i, p in enumerate(probabilities)
    }

    # ---- unknown / novelty gates ------------------------------------
    reason = ""
    distances = {}

    # Gate 1: low classifier confidence
    if confidence < UNKNOWN_THRESHOLD:
        prediction = "Unknown"
        reason = f"gate1: confidence {confidence:.3f} < {UNKNOWN_THRESHOLD}"

    # Gate 2: centroid / novelty
    elif CENTROIDS:
        distances = _centroid_distances(values)
        predicted_distance = distances.get(predicted_class, float("inf"))
        nearest_class, nearest_distance = min(
            distances.items(), key=lambda item: item[1]
        )

        if nearest_distance > NOVELTY_MAX_DIST:
            prediction = "Unknown"
            reason = (
                f"gate2: nearest centroid ({nearest_class}) is "
                f"{nearest_distance:.2f} > {NOVELTY_MAX_DIST} "
                f"(outside known training space)"
            )

        elif predicted_distance > NOVELTY_MAX_DIST:
            prediction = nearest_class
            reason = (
                f"gate2: XGB class {predicted_class} is {predicted_distance:.2f} "
                f"from its centroid; using nearest centroid {nearest_class}"
            )

        elif (
            nearest_class != predicted_class
            and nearest_distance <= predicted_distance * CENTROID_OVERRIDE_RATIO
        ):
            prediction = nearest_class
            reason = (
                f"gate2: centroid override {predicted_class} "
                f"({predicted_distance:.2f}) -> {nearest_class} "
                f"({nearest_distance:.2f})"
            )

        else:
            prediction = predicted_class
            reason = "accepted"

    # No centroid data
    else:
        prediction = predicted_class
        reason = "accepted (no centroid check available)"

    # ---- diagnostics ------------------------------------------------
    LAST_DECISION = {
        "xgb_class": predicted_class,
        "xgb_confidence": confidence,
        "final": prediction,
        "reason": reason,
        "distances": {k: round(v, 3) for k, v in distances.items()},
        "features": dict(values),
    }

    if DEBUG:
        print(
            f"[XGB DECISION] xgb={predicted_class} ({confidence * 100:.1f}%) "
            f"-> final={prediction} | {reason}"
        )
        if distances:
            print(f"[XGB DECISION] centroid distances: {LAST_DECISION['distances']}")
        if prediction == "Unknown" and CENTROIDS:
            z = _per_feature_z(values, predicted_class)
            if z:
                print(f"[XGB DECISION] per-feature z vs {predicted_class}: {z}")

    return prediction, confidence, probability_dict


# =====================================================
# CSV Prediction Utility
# =====================================================

def predict_csv(csv_file):
    df = pd.read_csv(csv_file)

    missing = [f for f in feature_cols if f not in df.columns]
    if missing:
        raise ValueError(f"Missing features in CSV: {missing}")

    print("\n" + "=" * 60)
    print("XGBOOST CSV PREDICTION")
    print("=" * 60)

    correct = 0
    total = len(df)

    for index, row in df.iterrows():
        reading = {f: row[f] for f in feature_cols}
        prediction, confidence, probabilities = predict_device(reading)

        print(f"\nSample {index + 1}")
        print(f"Prediction : {prediction}")
        print(f"Confidence : {confidence * 100:.2f}%")
        print("Probabilities:")
        for name, probability in probabilities.items():
            print(f"  {name:25} {probability * 100:.2f}%")

        if "Device" in df.columns:
            if str(prediction).strip() == str(row["Device"]).strip():
                correct += 1

    if "Device" in df.columns:
        accuracy = correct / total * 100 if total > 0 else 0
        print("\n" + "=" * 60)
        print(f"CSV Accuracy: {accuracy:.2f}%")
        print("=" * 60)


# =====================================================
# Test
# =====================================================

if __name__ == "__main__":
    print("\nTesting XGBoost predictor...\n")

    test_reading = {
        "P": 60.0,
        "Q1": -9.5,
        "I1_mag": 0.251,
        "I3_mag": 0.027,
        "I5_mag": 0.015,
        "I7_mag": 0.004,
    }

    prediction, confidence, probabilities = predict_device(test_reading)

    print("=" * 60)
    print("TEST RESULT")
    print("=" * 60)
    print(f"Prediction : {prediction}")
    print(f"Confidence : {confidence * 100:.2f}%")
    print("\nProbabilities:")
    for name, probability in probabilities.items():
        print(f"  {name:25} {probability * 100:.2f}%")
    print("=" * 60)
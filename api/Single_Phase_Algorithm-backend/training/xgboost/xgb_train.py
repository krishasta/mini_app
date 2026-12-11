from pathlib import Path

import joblib
import pandas as pd

from xgboost import XGBClassifier

from sklearn.metrics import (
    accuracy_score,
    classification_report,
    confusion_matrix,
)

from sklearn.model_selection import train_test_split
from sklearn.preprocessing import LabelEncoder


# =====================================================
# Project Root
# =====================================================

PROJECT_ROOT = Path(__file__).resolve().parents[2]


# =====================================================
# Configuration
# =====================================================

DATA_DIR = PROJECT_ROOT / "data" / "train"
MODEL_DIR = PROJECT_ROOT / "models" / "xgboost"
OUTPUT_DIR = PROJECT_ROOT / "outputs" / "xgboost"

MODEL_DIR.mkdir(parents=True, exist_ok=True)
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)


# =====================================================
# Features
# =====================================================

# Features present in the CSV training data
DATA_FEATURE_COLS = [
    "P",
    "Q1",
    "I1_mag",
    "I3_mag",
    "I5_mag",
    "I7_mag",
]


# Features actually given to XGBoost
FEATURE_COLS = [
    "P",
    "Q1",
    "I1_mag",
    "I3_mag",
    "I5_mag",
    "I7_mag",
]


# =====================================================
# Data Filtering
# =====================================================

# Minimum active appliance power
MIN_ACTIVE_POWER = 40.0

# Maximum reasonable fundamental reactive power
MAX_REASONABLE_Q = 80.0


# =====================================================
# Load Dataset
# =====================================================

def load_dataset():

    csv_files = sorted(DATA_DIR.glob("*.csv"))

    if not csv_files:
        raise FileNotFoundError(
            f"No CSV files found in:\n{DATA_DIR}"
        )

    print("=" * 60)
    print("XGBOOST TRAINING")
    print("=" * 60)

    print("Project Root :", PROJECT_ROOT)
    print("Training Data:", DATA_DIR)

    print("=" * 60)
    print(f"Found {len(csv_files)} dataset(s)")
    print("=" * 60)

    all_frames = []

    for file in csv_files:

        df = pd.read_csv(file)

        # -------------------------------------------------
        # Check required features
        # -------------------------------------------------

        missing = [
            c for c in DATA_FEATURE_COLS
            if c not in df.columns
        ]

        if missing:
            raise ValueError(
                f"{file.name} is missing columns:\n{missing}"
            )

        # -------------------------------------------------
        # Convert ML features to numeric
        # -------------------------------------------------

        df[DATA_FEATURE_COLS] = (
            df[DATA_FEATURE_COLS]
            .apply(pd.to_numeric, errors="coerce")
        )

        # -------------------------------------------------
        # Remove invalid samples
        # -------------------------------------------------

        before_nan = len(df)

        df = df.dropna(
            subset=DATA_FEATURE_COLS
        )

        removed_nan = before_nan - len(df)

        # -------------------------------------------------
        # Keep only ON / active appliance states
        # -------------------------------------------------

        before_active = len(df)

        df = df[
            df["P"] > MIN_ACTIVE_POWER
        ]

        removed_inactive = before_active - len(df)

        # -------------------------------------------------
        # Reasonable Q1 validation
        #
        # IMPORTANT:
        # Do NOT apply the old 0.06 harmonic limit here.
        #
        # I1_mag is fundamental current and can be much
        # larger than 0.06.
        # -------------------------------------------------

        before_clean = len(df)

        df = df[
            df["Q1"].abs() <= MAX_REASONABLE_Q
        ]

        removed_q = before_clean - len(df)

        removed = (
            removed_nan
            + removed_inactive
            + removed_q
        )

        # -------------------------------------------------
        # Get device / class name
        # -------------------------------------------------

        if "Device" in df.columns:

            df["device"] = (
                df["Device"]
                .astype(str)
                .str.strip()
            )

        else:

            # If Device column doesn't exist,
            # filename becomes the class name.
            df["device"] = file.stem

        # -------------------------------------------------
        # Remove empty device names
        # -------------------------------------------------

        df = df[
            df["device"].notna()
            & (df["device"] != "")
        ]

        all_frames.append(df)

        print(
            f"{file.stem:25} : "
            f"{len(df)} samples"
        )

        if removed:
            print(
                f"{'':25}   "
                f"removed {removed} invalid/inactive sample(s)"
            )

    # -----------------------------------------------------
    # Make sure at least one dataset survived
    # -----------------------------------------------------

    if not all_frames:
        raise RuntimeError(
            "No valid training datasets were found."
        )

    # -----------------------------------------------------
    # Combine all datasets
    # -----------------------------------------------------

    data = pd.concat(
        all_frames,
        ignore_index=True
    )

    print("\nTotal Samples :", len(data))

    print("\nClass Distribution")
    print(
        data["device"].value_counts()
    )

    return data


# =====================================================
# Class Centroids + Feature Scale
# =====================================================

def save_centroids(data):

    centroids = (
        data
        .groupby("device")[FEATURE_COLS]
        .mean()
        .to_dict(orient="index")
    )

    std = (
        data[FEATURE_COLS]
        .std()
        .replace(0, 1e-6)
        .to_dict()
    )

    joblib.dump(
        {
            "centroids": centroids,
            "std": std
        },
        MODEL_DIR / "xgboost_centroids.joblib",
    )

    print("\n" + "=" * 60)
    print("Class Centroids Saved")
    print("=" * 60)

    print(
        MODEL_DIR /
        "xgboost_centroids.joblib"
    )

    for device, values in centroids.items():

        print(f"\n{device}:")

        for feature, mean_val in values.items():

            print(
                f"  {feature:10} "
                f"mean={mean_val:.4f}  "
                f"std={std[feature]:.4f}"
            )


# =====================================================
# Train XGBoost
# =====================================================

def train_model(
    X_train,
    y_train,
    num_classes
):

    print("\nTraining XGBoost...\n")

    model = XGBClassifier(

        # Number of boosting trees
        n_estimators=180,

        # Maximum depth
        max_depth=2,

        # Learning rate
        learning_rate=0.05,

        # Randomly use 85% of samples
        subsample=0.85,

        # Avoid letting one feature dominate every tree
        colsample_bytree=0.8,

        # Regularization for steadier live behavior
        min_child_weight=5,
        reg_lambda=5.0,
        gamma=0.1,

        # Multiclass / binary probability output
        objective="multi:softprob",

        # Number of appliance classes
        num_class=num_classes,

        # Evaluation metric
        eval_metric="mlogloss",

        # Reproducibility
        random_state=42,

        # Use all CPU cores
        n_jobs=-1,
    )

    model.fit(
        X_train,
        y_train
    )

    return model


# =====================================================
# Evaluate Model
# =====================================================

def evaluate_model(
    model,
    X_test,
    y_test,
    label_encoder
):

    # =================================================
    # Predict probabilities
    # =================================================

    pred_proba = model.predict_proba(
        X_test
    )

    # =================================================
    # Select class with highest probability
    # =================================================

    pred_encoded = (
        pred_proba
        .argmax(axis=1)
        .astype(int)
    )

    # =================================================
    # Convert encoded prediction to appliance name
    # =================================================

    pred = label_encoder.inverse_transform(
        pred_encoded
    )

    # =================================================
    # Convert actual test labels to appliance names
    # =================================================

    y_test_names = label_encoder.inverse_transform(
        y_test
    )

    # =================================================
    # Accuracy
    # =================================================

    accuracy = accuracy_score(
        y_test_names,
        pred
    )

    print("\n" + "=" * 60)
    print("Accuracy")
    print("=" * 60)

    print(
        f"{accuracy * 100:.2f}%"
    )

    # =================================================
    # Classification Report
    # =================================================

    report = classification_report(
        y_test_names,
        pred
    )

    print("\nClassification Report")
    print("=" * 60)

    print(report)

    # =================================================
    # Confusion Matrix
    # =================================================

    classes = label_encoder.classes_

    cm = confusion_matrix(
        y_test_names,
        pred,
        labels=classes
    )

    cm_df = pd.DataFrame(
        cm,
        index=classes,
        columns=classes,
    )

    print("\nConfusion Matrix")
    print("=" * 60)

    print(cm_df)

    # =================================================
    # Feature Importance
    # =================================================

    importance = (
        pd.Series(
            model.feature_importances_,
            index=FEATURE_COLS,
        )
        .sort_values(
            ascending=False
        )
    )

    print("\nFeature Importance")
    print("=" * 60)

    print(importance)

    # =================================================
    # Print Sample Prediction Probabilities
    # =================================================

    print("\nSample Prediction Probabilities")
    print("=" * 60)

    for i in range(
        min(10, len(pred_proba))
    ):

        print(
            f"\nSample {i + 1}"
        )

        for class_index, probability in enumerate(
            pred_proba[i]
        ):

            class_name = (
                label_encoder.classes_[class_index]
            )

            print(
                f"  {class_name:20s} : "
                f"{probability * 100:.2f}%"
            )

        print(
            f"  Predicted             : "
            f"{pred[i]}"
        )

    # =================================================
    # Save Confusion Matrix
    # =================================================

    cm_df.to_csv(
        OUTPUT_DIR /
        "confusion_matrix.csv"
    )

    # =================================================
    # Save Feature Importance
    # =================================================

    importance.to_csv(
        OUTPUT_DIR /
        "feature_importance.csv",
        header=["Importance"]
    )

    # =================================================
    # Save Classification Report
    # =================================================

    with open(
        OUTPUT_DIR /
        "classification_report.txt",
        "w"
    ) as f:

        f.write(report)

    return accuracy


# =====================================================
# Save Model
# =====================================================

def save_model(
    model,
    label_encoder,
    accuracy,
    total_samples
):

    # =================================================
    # XGBoost Model
    # =================================================

    joblib.dump(
        model,
        MODEL_DIR /
        "xgboost_model.joblib"
    )

    # =================================================
    # Label Encoder
    # =================================================

    joblib.dump(
        label_encoder,
        MODEL_DIR /
        "xgboost_label_encoder.joblib"
    )

    # =================================================
    # Feature List
    # =================================================

    joblib.dump(
        FEATURE_COLS,
        MODEL_DIR /
        "xgboost_feature_cols.joblib"
    )

    # =================================================
    # Metadata
    # =================================================

    metadata = {

        "features": FEATURE_COLS,

        "classes": list(
            label_encoder.classes_
        ),

        "accuracy": accuracy,

        "num_samples": total_samples,

        "n_estimators":
            model.n_estimators,

        "max_depth":
            model.max_depth,

        "learning_rate":
            model.learning_rate,
    }

    joblib.dump(
        metadata,
        MODEL_DIR /
        "xgboost_metadata.joblib"
    )

    # =================================================
    # Print Saved Files
    # =================================================

    print("\n" + "=" * 60)
    print("Model Saved Successfully")
    print("=" * 60)

    print(
        MODEL_DIR /
        "xgboost_model.joblib"
    )

    print(
        MODEL_DIR /
        "xgboost_label_encoder.joblib"
    )

    print(
        MODEL_DIR /
        "xgboost_feature_cols.joblib"
    )

    print(
        MODEL_DIR /
        "xgboost_metadata.joblib"
    )


# =====================================================
# Main
# =====================================================

def main():

    # =================================================
    # Load Dataset
    # =================================================

    data = load_dataset()

    # =================================================
    # Make sure enough data exists
    # =================================================

    if len(data) == 0:

        raise RuntimeError(
            "No valid samples remain after filtering."
        )

    if data["device"].nunique() < 2:

        raise RuntimeError(
            "At least 2 appliance classes are required "
            "for XGBoost classification."
        )

    # =================================================
    # Save Class Centroids
    # =================================================

    save_centroids(data)

    # =================================================
    # Features
    # =================================================

    X = data[
        FEATURE_COLS
    ]

    # =================================================
    # Appliance Names
    # =================================================

    y = data["device"]

    # =================================================
    # Encode Appliance Names
    # =================================================

    label_encoder = LabelEncoder()

    y_encoded = label_encoder.fit_transform(
        y
    )

    print("\nEncoded Classes:")

    for index, name in enumerate(
        label_encoder.classes_
    ):

        print(
            f"  {index} -> {name}"
        )

    # =================================================
    # Train / Test Split
    # =================================================

    X_train, X_test, y_train, y_test = (
        train_test_split(
            X,
            y_encoded,
            test_size=0.20,
            random_state=42,
            stratify=y_encoded,
        )
    )

    print(
        "\nTraining Samples :",
        len(X_train)
    )

    print(
        "Testing Samples  :",
        len(X_test)
    )

    # =================================================
    # Train
    # =================================================

    num_classes = len(
        label_encoder.classes_
    )

    model = train_model(
        X_train,
        y_train,
        num_classes
    )

    # =================================================
    # Evaluate
    # =================================================

    accuracy = evaluate_model(
        model,
        X_test,
        y_test,
        label_encoder
    )

    # =================================================
    # Save
    # =================================================

    save_model(
        model,
        label_encoder,
        accuracy,
        len(data)
    )

    # =================================================
    # Completed
    # =================================================

    print(
        "\nXGBoost Training Completed Successfully."
    )


# =====================================================
# Entry Point
# =====================================================

if __name__ == "__main__":
    main()
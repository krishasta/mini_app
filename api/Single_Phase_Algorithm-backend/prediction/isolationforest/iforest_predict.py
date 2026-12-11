"""
prediction/isolationforest/iforest_predict.py
Evaluates disaggregated appliance signatures against state-specific Isolation Forest models.
"""

from pathlib import Path
import numpy as np
import pandas as pd
import joblib

# Resolve project root: prediction/isolationforest/ -> prediction/ -> PROJECT_ROOT
PROJECT_ROOT = Path(__file__).resolve().parents[2]
IFOREST_MODEL_DIR = PROJECT_ROOT / "models" / "iforest"

# In-memory caches to avoid disk I/O on every live event
_MODEL_CACHE = {}
_META_CACHE = {}


def _load_cached_model(device_name: str, state_name: str = "ON"):
    """Fetch model and metadata from cache, or load once from disk."""
    key = (device_name.lower().strip(), state_name.upper().strip())
    if key in _MODEL_CACHE:
        return _MODEL_CACHE[key], _META_CACHE.get(key)

    device_name = device_name.lower().strip()
    state_name = state_name.upper().strip()
    model_path = IFOREST_MODEL_DIR / f"{device_name}_{state_name}_iforest.joblib"
    meta_path = IFOREST_MODEL_DIR / f"{device_name}_{state_name}_metadata.joblib"

    if not model_path.exists():
        # Fallback check without state prefix if stored simply as {device}_iforest.joblib
        fallback_path = IFOREST_MODEL_DIR / f"{device_name}_iforest.joblib"
        if fallback_path.exists():
            model_path = fallback_path
            meta_path = IFOREST_MODEL_DIR / f"{device_name}_metadata.joblib"
        else:
            return None, None

    try:
        model = joblib.load(model_path)
        meta = joblib.load(meta_path) if meta_path.exists() else None
        _MODEL_CACHE[key] = model
        _META_CACHE[key] = meta
        return model, meta
    except Exception as e:
        print(f"[IFOREST LOAD ERROR] Could not load model for {key}: {e}")
        return None, None


def predict_fault(device_name: str, signature: dict, state: str = "ON") -> dict:
    """
    Evaluates an appliance signature against its trained Isolation Forest baseline.

    Parameters:
        device_name: The resolved appliance label (e.g., '50w_led', 'ceiling_fan')
        signature: Dict containing appliance features (P, Q1, I1_mag, I3_mag, ...)
        state: 'ON' or 'OFF'

    Returns:
        dict: {
            'evaluated': bool,
            'is_fault': bool,
            'health_score': float (0.0 to 100.0),
            'anomaly_score': float,
            'state': str
        }
    """
    if not device_name or device_name.lower() in ("unknown", "none"):
        return {
            "evaluated": False,
            "is_fault": False,
            "health_score": 100.0,
            "anomaly_score": 0.0,
            "state": state,
            "reason": "Unidentified appliance"
        }

    model, meta = _load_cached_model(device_name, state)
    if model is None:
        return {
            "evaluated": False,
            "is_fault": False,
            "health_score": 100.0,
            "anomaly_score": 0.0,
            "state": state,
            "reason": f"No Isolation Forest model found for {device_name}_{state}"
        }

    feature_cols = meta.get("features", ["P", "Q1", "I1_mag", "I3_mag", "I5_mag", "I7_mag"])

    # Align input keys with trained feature column names
    row_data = {}
    for col in feature_cols:
        val = signature.get(col)
        if val is None:
            # Handle potential suffix variations (e.g., I3 vs I3_mag)
            val = signature.get(f"{col}_mag", 0.0)
        row_data[col] = float(val) if val is not None else 0.0

    X = pd.DataFrame([row_data])[feature_cols]

    # Model evaluation
    pred = model.predict(X)[0]                # 1 = Normal, -1 = Anomaly
    score = float(model.decision_function(X)[0])  # Higher = Normal, Negative = Anomaly

    # Map raw decision function to an intuitive 0-100% Health Index
    # decision_function typically sits between -0.30 (severe outlier) and +0.20 (inlier centroid)
    health_score = float(np.clip((score + 0.20) / 0.40 * 100.0, 0.0, 100.0))

    return {
        "evaluated": True,
        "is_fault": bool(pred == -1),
        "health_score": round(health_score, 1),
        "anomaly_score": round(score, 4),
        "state": state
    }
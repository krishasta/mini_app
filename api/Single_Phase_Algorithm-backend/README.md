# Single Phase Algorithm — NILM Live Monitoring

Non-Intrusive Load Monitoring (NILM) application. It reads live power-meter data
over MQTT, detects ON/OFF load events, identifies the appliance with **XGBoost**,
and checks appliance health with per-device **Isolation Forest** models.
A live dashboard is served at `http://localhost:8080`.

## Pipeline

```
MQTT reading -> data-quality check -> event detector (adaptive baseline, debounce,
settling, hysteresis, cooldown) -> ON  : XGBoost classify + create instance
                                   OFF : match active instance, else classifier
                                  -> Isolation Forest fault / health score
```

## Folder structure

```
Single_Phase_Algorithm/
├── main.py                  # Entry point (MQTT + event detection + dashboard)
├── instance_manager.py      # Tracks active appliance instances
├── load_group_manager.py    # Groups/matches ON-OFF events
├── prediction/
│   ├── xgboost/xgb_predict.py               # Appliance classification
│   └── isolationforest/iforest_predict.py   # Fault / health scoring
├── training/
│   ├── xgboost/xgb_train.py
│   └── isolationforest/iforest_train.py
├── models/
│   ├── xgboost/             # model, label encoder, features, metadata, centroids
│   └── iforest/             # one *_ON model + metadata per appliance
├── data/train/              # Training CSVs (Ceiling_fan, Led_tube, laptop_charger_1)
├── outputs/xgboost/         # Classification report, confusion matrix, importances
├── requirements.txt
└── README.md
```

## Setup & run

```bash
pip install -r requirements.txt
python main.py
```

Broker, topic and thresholds are constants at the top of `main.py`
(`BROKER`, `PORT`, `TOPIC`, `HTTP_PORT`, ...).

## Retrain models

```bash
python training/xgboost/xgb_train.py
python training/isolationforest/iforest_train.py
```

Both read CSVs from `data/train/` (columns: `P, Q1, I1_mag, I3_mag, I5_mag, I7_mag`).
To add an appliance: drop its CSV into `data/train/` and retrain both models.

## Supported appliances

Ceiling fan, LED tube, laptop charger (XGBoost accuracy on the training split: 99.2 %).

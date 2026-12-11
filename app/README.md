# ⚡ R-Phase Power Quality & Waveform Analyzer (Flutter)

A real-time electrical telemetry, harmonic decomposition, and waveform reconstruction application built with Flutter and MQTT.

![Dashboard Preview](assets/preview.png)

---

## 🌟 Key Features

1. **Dual-Trace Oscilloscope ($CH1$ Current / $CH2$ Voltage)**
   - High-FPS canvas with CRT phosphor glow, sub-division reticles, zero-crossing axis, and interactive cursor measurement.
   - Synthesizes 4-cycle continuous waveforms using Fourier harmonic decomposition:
     $$i(t) = \sum_{n \in \{1,3,5,7,9,11,13,15\}} I_n \sqrt{2} \sin(n \cdot 2\pi f t + \theta_n)$$
     $$v(t) = V_{\text{rms}} \sqrt{2} \sin(2\pi f t + \phi_R)$$
   - Cycle zoom (1C, 2C, 4C, 8C), Channel enable toggles, Freeze/Run, and Glow effects.

2. **Harmonic Spectrum Analyzer ($I_1 - I_{15}$)**
   - Interactive bar chart displaying odd harmonic orders ($1\text{st}, 3\text{rd}, 5\text{th}, 7\text{th}, 9\text{th}, 11\text{th}, 13\text{th}, 15\text{th}$).
   - Toggle between **RMS Current ($A$)** and **$\%$ of Fundamental ($I_1$)**.
   - Standard IEEE 519 / EN 50160 THD limit evaluation.

3. **Live Power History & Energy Tracking ($P / Q / S$)**
   - Multi-series real-time rolling trend line chart for:
     - $P$: Active / Real Power ($\text{W}$)
     - $Q$: Reactive Power ($\text{VAR}$)
     - $S$: Apparent Power ($\text{VA}$)
   - Live Active Energy Integrator ($\text{kWh}$) and session min/max voltage/current/power records.

4. **Automated Power Quality Diagnostics**
   - Load Classification inference:
     - Linear Resistive (Heaters/Incandescent)
     - Non-linear / SMPS Rectifier (High 3rd/5th harmonics, $CF > 2.0$)
     - Inductive Motor / Transformer ($\text{Lagging } \phi < -20^\circ$)
     - Capacitive Filter Bank ($\text{Leading } \phi > +15^\circ$)
   - Real-time Anomaly Event Log (Voltage sags/swells, high THD, poor power factor).

5. **Flexible MQTT Connectivity & Built-in Simulator**
   - Live MQTT broker connection (TCP socket on desktop/mobile or WebSocket on web).
   - Built-in **Multi-Scenario Simulator Mode** to test with rich dynamic waveforms offline without physical hardware.

---

## 🚀 How to Run

### 1. Run on Windows Desktop
```bash
cd app
flutter run -d windows
```

### 2. Run on Chrome Web
```bash
cd app
flutter run -d chrome
```

### 3. Run with Python Backend or Simulator
- Launch the Flutter app.
- By default, the app starts with the **Simulator** generating rich fluctuating waveforms.
- Click **CONFIG** in the top bar to connect to your live MQTT broker (e.g. `192.168.0.16`, port `1883`, topic `power/meter/meter_3ph/data`).

---

## 📁 Architecture Overview

```
app/
├── lib/
│   ├── main.dart                          # App entry point & provider wiring
│   ├── models/
│   │   └── power_data.dart                # Telemetry & Fourier harmonic vector models
│   ├── services/
│   │   └── mqtt_service.dart              # MQTT TCP client & multi-scenario simulator
│   ├── providers/
│   │   └── power_analyzer_provider.dart   # Central reactive state & energy accumulator
│   ├── theme/
│   │   └── app_theme.dart                 # Industrial cyber dark theme & design tokens
│   ├── screens/
│   │   └── dashboard_screen.dart          # Responsive widescreen / stacked dashboard
│   └── widgets/
│       ├── oscilloscope_view.dart         # Dual-channel custom painted oscilloscope
│       ├── harmonics_chart_view.dart      # Harmonic spectrum bar analyzer
│       ├── power_trend_chart_view.dart    # Live rolling time-series power trend
│       ├── metric_card.dart               # Digital telemetry KPI card
│       ├── power_quality_panel.dart       # Load inference, power triangle & alarms
│       └── connection_settings_dialog.dart# Broker & simulator settings modal
└── test/
    └── widget_test.dart                   # Unit tests for models & harmonic DSP
```

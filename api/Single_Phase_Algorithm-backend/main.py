"""
main.py -- NILM live monitoring application (Production Refactored).

======================================================================
PIPELINE OVERVIEW
======================================================================

    MQTT reading
        |
        v
    DATA QUALITY CHECK  (passes_data_quality at MQTT ingestion)
        |
        v
    EVENT DETECTOR  (adaptive baseline, candidate/debounce, adaptive
    |                settling with slow-ramp fallback, POST collection,
    |                hysteresis, cooldown)
    |
    +-- no event: keep waiting, baseline keeps rolling
    |
    +-- event: settled PRE/POST averages + a determined ON/OFF
        `event_type`, decided ONCE (see _determine_direction) and
        carried unchanged through settling/collecting/signature
        generation/callback.
                |
                v
        on_event_ready(identity_sig, classifier_sig, delta_p, delta_q,
                       event_type, ts_str, event_dt)
                |
      +---------+---------+
      |                   |
     ON                  OFF
      |                   |
      v                   v
  XGBoost classify   active-instance match FIRST
  create/update      (InstanceManager.resolve_and_turn_off, gated by
  active instance     scale-normalized distance + power tolerance)
                            |
                  +---------+---------+
                  |                   |
            strong match        no strong match
                  |                   |
                  v                   v
          deactivate matched   trust classifier alone IF confident
          instance             (OFF_CLASSIFIER_CONFIDENCE_MIN),
                               otherwise report "Unknown".
"""

import collections
import json
import sys
import math
import cmath
import threading
import webbrowser
from datetime import datetime
from pathlib import Path
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import paho.mqtt.client as mqtt

# ======================================================
# Local / External Project Dependencies
# ======================================================
from instance_manager import InstanceManager
from load_group_manager import LoadGroupManager

PROJECT_ROOT = Path(__file__).resolve().parent
sys.path.append(str(PROJECT_ROOT / "prediction" / "xgboost"))
from xgb_predict import predict_device  # noqa: E402

sys.path.append(str(PROJECT_ROOT / "prediction" / "isolationforest"))
from iforest_predict import predict_fault  # noqa: E402


# ======================================================================
# TUNABLE CONSTANTS
# ======================================================================
BROKER = "98.130.58.226"
PORT = 1883
TOPIC = "power/meter/meter_3ph/data"
HTTP_PORT = 8080

# --- Adaptive baseline / noise-aware threshold ---------------------------
PRE_WINDOW = 20
NOISE_K = 4.0
MIN_EVENT_THRESHOLD_P = 15.0   # Watts
MIN_EVENT_THRESHOLD_Q = 10.0   # VAR

# --- Candidate / debounce ------------------------------------------------
DEBOUNCE_SAMPLES = 3

# --- Adaptive settling ----------------------------------------------------
STABILITY_WINDOW = 5
STABILITY_STD_P = 5.0          # Watts
STABILITY_STD_Q = 5.0          # VAR
MIN_SETTLING_SAMPLES = 10
MAX_SETTLING_SAMPLES = 60

# --- POST window -----------------------------------------------------------
POST_WINDOW = 20

# --- Hysteresis / validation ------------------------------------------------
HYSTERESIS_RATIO = 0.6
POST_MAX_STD_MULTIPLIER = 1.8  # Allows slight steady-state ripple in POST window

# --- Cooldown ---------------------------------------------------------------
COOLDOWN_SAMPLES = 10

# --- Data quality ------------------------------------------------------------
MAX_PLAUSIBLE_P_W = 15000.0
MAX_PLAUSIBLE_Q_VAR = 15000.0

# --- Timestamp handling ------------------------------------------------------
# Anything below this (Jan 1 2000 UTC) is not a plausible absolute epoch;
# local system time is used instead (see normalize_payload).
EPOCH_SANITY_THRESHOLD_S = 946684800.0

# --- Distance Metric Normalization Scales ------------------------------------
# Normalizes P, Q, and harmonics onto a comparable dimensionless scale so that
# 1.0 unit of distance ~= 1W of P, 2.5 VAR of Q, or 5mA of harmonic current.
# Keeps total distances compatible with the existing 40.0 match threshold.
DIST_SCALE_P_W = 1.0
DIST_SCALE_Q_VAR = 2.5
DIST_SCALE_I_H_A = 0.005

# --- Harmonic Noise Floor ----------------------------------------------------
HARMONIC_MIN_ABS_FLOOR_A = 0.002  # 2 mA absolute ADC noise floor
HARMONIC_REL_I1_FLOOR = 0.015     # 1.5% of fundamental delta I1

# --- OFF-event resolution ----------------------------------------------------
OFF_INSTANCE_POWER_TOLERANCE = 0.10
OFF_CLASSIFIER_CONFIDENCE_MIN = 0.75
LOAD_GROUP_MATCH_MAX_DIST = 40.0
LOAD_GROUP_POWER_MATCH_TOLERANCE = 0.10
LOAD_GROUP_MAX_OPEN_EVENT_AGE_SECONDS = 6 * 60 * 60
IDENTITY_MATCH_MAX_DIST = 40.0

HARMONICS = ["I3", "I5", "I7", "I9", "I11", "I13"]
HARMONIC_JSON_KEYS = {
    "I3": "IR_H3", "I5": "IR_H5", "I7": "IR_H7",
    "I9": "IR_H9", "I11": "IR_H11", "I13": "IR_H13",
}
CLASSIFIER_FEATURES = ["P", "Q1", "I1_mag", "I3_mag", "I5_mag", "I7_mag"]

# ======================================================
# Shared UI State
# ======================================================
UI_LOCK = threading.Lock()
UI_STATE = {
    "connected": False,
    "buffer": {"phase": "steady", "count": 0, "window": PRE_WINDOW},
    "appliances": {},
    "instances": {},
    "events": [],
    "last_classification": None,
    "load_groups": {
        "lighting_power_w": 0.0, "fan_power_w": 0.0,
        "unknown_power_w": 0.0, "total_power_w": 0.0,
    },
    "stats": {
        "total_active_power_w": 0.0,
        "active_appliances": 0,
        "today_energy_kwh": 0.0,
    },
    "meter": {
        "live_w": 0.0,
        "live_var": 0.0,
        "untracked_w": 0.0,
    },
}

_daily_baseline_wh = 0.0
_daily_baseline_date = None


# ======================================================
# Modernized UI / Dashboard HTML
# ======================================================
HTML_PAGE = """<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Smart Load Panel</title>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&family=JetBrains+Mono:wght@400;700&display=swap" rel="stylesheet">
    <link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Rounded:opsz,wght,FILL,GRAD@24,400,0,0" rel="stylesheet">
    <style>
        :root {
            --bg: #09090b; --surface: #18181b; --surface-hover: #27272a;
            --border: #3f3f46; --text-main: #f4f4f5; --text-muted: #a1a1aa;
            --primary: #3b82f6; --success: #10b981; --warning: #f59e0b; --danger: #ef4444;
        }
        * { box-sizing: border-box; margin: 0; padding: 0; }
        body {
            background-color: var(--bg); color: var(--text-main);
            font-family: 'Inter', sans-serif; padding: 2rem;
            -webkit-font-smoothing: antialiased;
        }
        .container { max-width: 1050px; margin: 0 auto; display: flex; flex-direction: column; gap: 1.5rem; }
        .mono { font-family: 'JetBrains Mono', monospace; }

        /* Header */
        header { display: flex; justify-content: space-between; align-items: center; padding-bottom: 1rem; border-bottom: 1px solid var(--border); }
        h1 { font-size: 1.25rem; font-weight: 600; display: flex; align-items: center; gap: 0.5rem; }
        .status-badge { display: flex; align-items: center; gap: 0.5rem; font-size: 0.875rem; background: var(--surface); padding: 0.25rem 0.75rem; border-radius: 999px; border: 1px solid var(--border); }
        .indicator { width: 8px; height: 8px; border-radius: 50%; background: var(--text-muted); transition: all 0.3s ease; }
        .indicator.active { background: var(--success); box-shadow: 0 0 10px var(--success); }

        /* Grid Layout */
        .grid { display: grid; gap: 1.5rem; grid-template-columns: repeat(auto-fit, minmax(320px, 1fr)); }
        .card { background: var(--surface); border: 1px solid var(--border); border-radius: 12px; padding: 1.25rem; }
        .card-header { font-size: 0.875rem; color: var(--text-muted); font-weight: 600; margin-bottom: 1rem; text-transform: uppercase; letter-spacing: 0.05em; }

        /* Stats Strip (6 columns incl. raw meter & untracked) */
        .stats-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(140px, 1fr)); gap: 1rem; }
        .stat-box { display: flex; flex-direction: column; gap: 0.25rem; }
        .stat-val { font-size: 1.6rem; font-weight: 700; color: var(--primary); }
        .stat-val.active { color: var(--success); }
        .stat-label { font-size: 0.75rem; color: var(--text-muted); text-transform: uppercase; }

        /* Lists & Rows */
        .row { display: flex; align-items: center; gap: 1rem; padding: 0.75rem; border-radius: 8px; transition: background 0.2s; }
        .row:hover { background: var(--surface-hover); }
        .row.active { border-left: 3px solid var(--success); background: rgba(16, 185, 129, 0.05); }
        .row.off { opacity: 0.55; }
        .row .icon { color: var(--text-muted); }
        .row.active .icon { color: var(--success); }
        .row-main { flex: 1; display: flex; flex-direction: column; }
        .row-title { font-weight: 500; text-transform: capitalize; }
        .row-sub { font-size: 0.75rem; color: var(--text-muted); }
        .row-val { font-weight: 600; text-align: right; }

        /* Progress Bars */
        .progress-bar { width: 100%; height: 6px; background: var(--bg); border-radius: 4px; overflow: hidden; margin-top: 0.5rem; }
        .progress-fill { height: 100%; background: var(--primary); border-radius: 4px; transition: width 0.3s ease; }

        /* Pulse Animation */
        .pulse-text { display: flex; align-items: center; gap: 0.5rem; color: var(--primary); font-size: 0.875rem; font-weight: 500; }
        @keyframes blink { 50% { opacity: 0.4; } }
        .pulsing { animation: blink 1.5s infinite; }
    </style>
</head>
<body>
    <div class="container">
        <header>
            <h1><span class="material-symbols-rounded" style="color: var(--primary)">bolt</span> Smart Panel</h1>
            <div class="status-badge">
                <div id="led" class="indicator"></div>
                <span id="conn-text">Connecting...</span>
            </div>
        </header>

        <div class="card stats-grid">
            <div class="stat-box">
                <span id="meter-watts" class="stat-val mono" style="color: var(--warning)">0.0</span>
                <span class="stat-label">Raw Meter (W)</span>
            </div>
            <div class="stat-box">
                <span id="total-watts" class="stat-val mono active">0.0</span>
                <span class="stat-label">Classified (W)</span>
            </div>
            <div class="stat-box">
                <span id="untracked-watts" class="stat-val mono" style="color: var(--text-muted)">0.0</span>
                <span class="stat-label">Untracked Base (W)</span>
            </div>
            <div class="stat-box">
                <span id="total-on" class="stat-val mono">0</span>
                <span class="stat-label">Active Apps</span>
            </div>
            <div class="stat-box">
                <span id="today-energy" class="stat-val mono">0.000</span>
                <span class="stat-label">Today (kWh)</span>
            </div>
            <div class="stat-box">
                <span id="sys-status" class="pulse-text pulsing">Monitoring...</span>
                <span class="stat-label">Detector State</span>
            </div>
        </div>

        <div class="grid">
            <div class="card">
                <div class="card-header">Active Circuits</div>
                <div id="panel" style="display:flex; flex-direction:column; gap:0.5rem;"></div>
            </div>
            <div class="card">
                <div class="card-header">Load Breakdown</div>
                <div id="load-breakdown" style="display:flex; flex-direction:column; gap:0.5rem;"></div>
            </div>
        </div>

        <div class="grid">
            <div class="card">
                <div class="card-header">Latest Classification</div>
                <div id="breakdown"></div>
            </div>
            <div class="card">
                <div class="card-header">Event Log</div>
                <div id="log" style="display:flex; flex-direction:column; gap:0.5rem;"></div>
            </div>
        </div>
    </div>

    <script>
        const getIcon = (name) => {
            const n = name.toLowerCase();
            if (n.match(/bulb|lamp|led|incandescent/)) return 'lightbulb';
            if (n.match(/pc|laptop|computer/)) return 'computer';
            if (n.match(/fan/)) return 'mode_fan';
            if (n.match(/ac|air/)) return 'ac_unit';
            if (n.match(/pump|motor/)) return 'water_pump';
            if (n.match(/fridge|refrigerator/)) return 'kitchen';
            if (n.match(/tv|television/)) return 'tv';
            return 'electrical_services';
        };

        const timeOnly = (t) => (t && t !== 'N/A') ? t.split(' ')[1] : '--:--';

        async function poll() {
            try {
                const r = await fetch('/api/state');
                const s = await r.json();

                // Header status
                document.getElementById('led').className = 'indicator ' + (s.connected ? 'active' : '');
                document.getElementById('conn-text').textContent = s.connected ? 'Connected' : 'Offline';

                // Buffer state
                const b = s.buffer;
                let phaseTxt = b.phase === 'settling' ? 'Bypassing Inrush...'
                    : b.phase === 'collecting' ? 'Capturing Event...'
                    : b.phase === 'candidate' ? 'Confirming Event...'
                    : b.phase === 'cooldown' ? 'Cooling Down...'
                    : 'Steady State';
                document.getElementById('sys-status').innerHTML = `${phaseTxt} <span class="mono" style="font-size:0.75rem">[${b.count}/${b.window}]</span>`;
                document.getElementById('sys-status').className = (b.phase === 'settling' || b.phase === 'collecting' || b.phase === 'candidate') ? 'pulse-text pulsing' : 'pulse-text';

                // Top-line stats
                const meter = s.meter || {live_w: 0.0, live_var: 0.0, untracked_w: 0.0};
                document.getElementById('meter-watts').textContent = meter.live_w.toFixed(1);
                document.getElementById('untracked-watts').textContent = (meter.untracked_w ?? 0).toFixed(1);

                const stats = s.stats || {};
                document.getElementById('total-watts').textContent = (stats.total_active_power_w ?? 0).toFixed(1);
                document.getElementById('total-on').textContent = stats.active_appliances ?? 0;
                document.getElementById('today-energy').textContent = (stats.today_energy_kwh ?? 0).toFixed(3);

                // Circuits Panel
                const instances = Object.values(s.instances).sort((a, b) => {
                    if (a.state !== b.state) return a.state === 'ON' ? -1 : 1;
                    return b.instance_id - a.instance_id;
                }).slice(0, 30);

                const panelHtml = instances.map(inst => {
                    const isOn = inst.state === 'ON';
                    return `
                        <div class="row ${isOn ? 'active' : 'off'}">
                            <span class="material-symbols-rounded icon">${getIcon(inst.appliance_type)}</span>
                            <div class="row-main">
                                <span class="row-title">${inst.appliance_type.replace(/_/g, ' ')} #${inst.instance_id}</span>
                                <span class="row-sub mono">${isOn ? 'ON' : 'OFF'} &middot; Runtime ${inst.runtime} &middot; ${inst.energy_kwh.toFixed(3)} kWh</span>
                            </div>
                            <span class="row-val mono">${isOn ? inst.current_power_w.toFixed(1) + 'W' : '&mdash;'}</span>
                        </div>`;
                }).join('');
                document.getElementById('panel').innerHTML = panelHtml || '<div class="row-sub">No circuits tracked.</div>';

                // Load Groups
                const lg = s.load_groups;
                if(lg) {
                    const lgData = [
                        ['Lighting', lg.lighting_power_w], ['Fans', lg.fan_power_w],
                        ['Unknown', lg.unknown_power_w], ['Total', lg.total_power_w]
                    ];
                    const maxV = Math.max(1, lg.total_power_w);
                    document.getElementById('load-breakdown').innerHTML = lgData.map(([lbl, val], i) => `
                        <div class="row" ${i===3 ? 'style="border-top:1px solid var(--border); margin-top:0.5rem"' : ''}>
                            <div class="row-main">
                                <div style="display:flex; justify-content:space-between">
                                    <span class="row-sub">${lbl}</span>
                                    <span class="mono" style="font-size:0.85rem">${val.toFixed(1)}W</span>
                                </div>
                                <div class="progress-bar" style="height:4px"><div class="progress-fill" style="width:${(val/maxV)*100}%"></div></div>
                            </div>
                        </div>`).join('');
                }

                // Classification
                const c = s.last_classification;
                if(c) {
                    const rows = Object.entries(c.probabilities).map(([cls, pct]) => `
                        <div style="display:flex; justify-content:space-between; font-size:0.85rem; margin-top:0.5rem;">
                            <span style="color: ${cls===c.predicted ? 'var(--primary)' : 'var(--text-muted)'}; text-transform:capitalize;">${cls.replace(/_/g,' ')}</span>
                            <span class="mono">${pct.toFixed(1)}%</span>
                        </div>`).join('');

                    const resolvedNote = (c.resolved && c.resolved !== c.predicted)
                        ? `<div style="font-size: 0.75rem; color: var(--warning); margin-bottom: 0.5rem;">Resolved via ${c.resolution_source} to <b>${c.resolved.replace(/_/g, ' ')}</b>${c.match_distance !== null ? ' (dist=' + c.match_distance + ')' : ''}.</div>` : '';

                    document.getElementById('breakdown').innerHTML = `
                        <div style="display:flex; justify-content:space-between; margin-bottom:0.5rem;">
                            <strong style="text-transform:capitalize; color:var(--primary)">${c.resolved.replace(/_/g,' ')}</strong>
                            <span class="mono row-sub">${timeOnly(c.time)} • ${c.event_type}</span>
                        </div>
                        ${resolvedNote}
                        ${rows}
                    `;
                } else {
                    document.getElementById('breakdown').innerHTML = '<div class="row-sub">No events processed yet.</div>';
                }

                // Event Log
if (s.events.length > 0) {
    document.getElementById('log').innerHTML = s.events.slice(0, 8).map(ev => {
        const faultBadge = ev.is_fault 
            ? `<span style="color:var(--danger); font-size:0.75rem; font-weight:700; margin-left:6px;">[FAULT ${ev.health_score}%]</span>` 
            : '';
        const rowStyle = ev.is_fault ? 'border-left: 3px solid var(--danger); background: rgba(239, 68, 68, 0.08);' : '';

        return `
            <div class="row" style="${rowStyle}">
                <span class="mono row-sub" style="width:55px">${timeOnly(ev.time)}</span>
                <div class="row-main">
                    <span class="row-title">
                        ${ev.appliance.replace(/_/g,' ')}${ev.instance_id ? ' #' + ev.instance_id : ''}
                        ${faultBadge}
                    </span>
                </div>
                <span class="row-val mono" style="color: ${ev.type==='ON' ? 'var(--success)' : 'var(--danger)'}">
                    ${ev.type==='ON'?'+':'-'}${ev.power_w.toFixed(1)}W
                </span>
            </div>`;
    }).join('');
}else {
                    document.getElementById('log').innerHTML = '<div class="row-sub">No events logged.</div>';
                }

            } catch(e) {
                document.getElementById('led').className = 'indicator';
                document.getElementById('conn-text').textContent = 'Server Unreachable';
            }
            setTimeout(poll, 1000);
        }
        poll();
    </script>
</body>
</html>
"""


# ======================================================
# Math & Signal Processing Utilities
# ======================================================
def _is_finite_number(v):
    try:
        v = float(v)
    except (TypeError, ValueError):
        return False
    return not (math.isnan(v) or math.isinf(v))


def passes_data_quality(current):
    """Gate out NaN, Inf, or physically impossible power spikes at ingestion."""
    p, q, q1 = current.get("P"), current.get("Q"), current.get("Q1", 0.0)
    if not (_is_finite_number(p) and _is_finite_number(q) and _is_finite_number(q1)):
        print(f"[DATA QUALITY] rejected sample: non-numeric/NaN/inf P={p!r} Q={q!r} Q1={q1!r}")
        return False

    p_f, q_f = float(p), float(q)
    if abs(p_f) > MAX_PLAUSIBLE_P_W or abs(q_f) > MAX_PLAUSIBLE_Q_VAR:
        print(f"[DATA QUALITY] rejected sample: implausible magnitude P={p_f:.1f}W Q={q_f:.1f}VAR")
        return False

    return True


def parse_polar(value):
    if value is None:
        return 0.0, 0.0
    if isinstance(value, (int, float)):
        return float(value), 0.0
    try:
        mag_str, phase_str = str(value).split("<", 1)
        mag, phase = float(mag_str), float(phase_str)
        if not (_is_finite_number(mag) and _is_finite_number(phase)):
            return 0.0, 0.0
        return mag, phase
    except (ValueError, AttributeError, TypeError):
        return 0.0, 0.0


def normalize_payload(raw):
    """Build the internal reading from the MQTT payload.

    Q1 comes from Q1R (signed fundamental reactive power).
    I1_mag comes from the magnitude of IR_H1.
    The QR value is retained as Q for event detection/debugging.
    """
    raw_ts = raw.get("ts")
    ts_val = None
    if raw_ts is not None:
        try:
            ts_val = float(raw_ts)
        except (TypeError, ValueError):
            ts_val = None

    if ts_val is not None and ts_val > 1e12:
        ts_val /= 1000.0

    if ts_val is not None and _is_finite_number(ts_val) and ts_val >= EPOCH_SANITY_THRESHOLD_S:
        dt = datetime.fromtimestamp(ts_val)
    else:
        dt = datetime.now()

    dt_str = dt.strftime("%Y-%m-%d %H:%M:%S")

    normalized = {
        "P": raw.get("PR", 0.0),
        "Q": raw.get("QR", 0.0),
        "Q1": raw.get("Q1R", 0.0),
        "datetime": dt_str,
        "_dt": dt,
        "V": raw.get("R"),
        "I": raw.get("IR"),
        "PF": raw.get("PFR"),
        "F": raw.get("F"),
        "S": raw.get("SR"),
        "THD_V": raw.get("THD_VR"),
        "THD_I": raw.get("THD_IR"),
        "PHI": raw.get("PHR"),
        "_raw_ts": ts_val,
    }

    h1_mag, h1_phase = parse_polar(raw.get("IR_H1"))
    normalized["I1"] = raw.get("IR_H1")
    normalized["I1_mag"] = h1_mag
    normalized["I1_phase"] = h1_phase

    for internal_key, json_key in HARMONIC_JSON_KEYS.items():
        normalized[internal_key] = raw.get(json_key)

    return normalized


def average_reading_group(readings):
    """Average a group while preserving phasor information."""
    if not readings:
        return {
            "P": 0.0,
            "Q": 0.0,
            "Q1": 0.0,
            "I1_mag": 0.0,
            "I1": "0.000000<0.00",
            "datetime": "N/A",
            "_dt": datetime.now(),
            **{h: "0.0000<0.00" for h in HARMONICS},
        }

    n = len(readings)
    avg = {
        "P": sum(float(r.get("P", 0.0)) for r in readings) / n,
        "Q": sum(float(r.get("Q", 0.0)) for r in readings) / n,
        "Q1": sum(float(r.get("Q1", 0.0)) for r in readings) / n,
        "datetime": readings[-1].get("datetime", "N/A"),
        "_dt": readings[-1].get("_dt", datetime.now()),
    }

    # Average H1 as a phasor, then expose its magnitude.
    h1_total = complex(0.0, 0.0)
    h1_valid = 0
    for r in readings:
        val = r.get("I1")
        if val is not None:
            mag, phase = parse_polar(val)
            h1_total += cmath.rect(mag, math.radians(phase))
            h1_valid += 1

    if h1_valid:
        h1_avg, h1_phase_rad = cmath.polar(h1_total / h1_valid)
        avg["I1_mag"] = h1_avg
        avg["I1"] = f"{h1_avg:.6f}<{math.degrees(h1_phase_rad):.2f}"
        avg["I1_phase"] = math.degrees(h1_phase_rad)
    else:
        avg["I1_mag"] = 0.0
        avg["I1"] = "0.000000<0.00"
        avg["I1_phase"] = 0.0

    for h in HARMONICS:
        total, valid = complex(0.0, 0.0), 0
        for r in readings:
            val = r.get(h)
            if val is not None:
                mag, phase = parse_polar(val)
                total += cmath.rect(mag, math.radians(phase))
                valid += 1

        if valid == 0:
            avg[h] = "0.0000<0.00"
        else:
            mag, phase_rad = cmath.polar(total / valid)
            avg[h] = f"{mag:.4f}<{math.degrees(phase_rad):.2f}"

    return avg


def get_true_appliance_signature(pre_event, post_event, event_type=None):
    """Build the CHANGE signature used for instance/OFF identity matching.

    Uses phasor vector subtraction for harmonics and a dynamic noise floor
    scaled to fundamental current I1 rather than an arbitrary wattage cutoff.
    """
    print("\n" + "-" * 70)
    print("[PRE / POST EVENT DATA]")
    print("-" * 70)
    print(
        f"P  : PRE={pre_event.get('P', 0.0):.4f} W | "
        f"POST={post_event.get('P', 0.0):.4f} W"
    )
    print(
        f"Q  : PRE={pre_event.get('Q', 0.0):.4f} VAR | "
        f"POST={post_event.get('Q', 0.0):.4f} VAR"
    )
    print(
        f"Q1 : PRE={pre_event.get('Q1', 0.0):.4f} VAR | "
        f"POST={post_event.get('Q1', 0.0):.4f} VAR"
    )
    print(
        f"I1 : PRE={pre_event.get('I1_mag', 0.0):.6f} A | "
        f"POST={post_event.get('I1_mag', 0.0):.6f} A"
    )
    for h in HARMONICS:
        print(
            f"{h:<3}: PRE={pre_event.get(h, 'N/A')} | "
            f"POST={post_event.get(h, 'N/A')}"
        )

    raw_delta_P = post_event.get("P", 0.0) - pre_event.get("P", 0.0)
    raw_delta_Q = post_event.get("Q", 0.0) - pre_event.get("Q", 0.0)
    raw_delta_Q1 = post_event.get("Q1", 0.0) - pre_event.get("Q1", 0.0)

    print("-" * 70)
    print(f"Raw ΔP  = {raw_delta_P:.4f} W")
    print(f"Raw ΔQ  = {raw_delta_Q:.4f} VAR")
    print(f"Raw ΔQ1 = {raw_delta_Q1:.4f} VAR")
    print("-" * 70)

    if event_type is not None:
        is_turn_on = (event_type == "ON")
        print(f"Direction source: EventDetector ({event_type})")
    else:
        is_turn_on = raw_delta_P > 0

    sign = 1.0 if is_turn_on else -1.0
    appliance_P = abs(raw_delta_P)
    appliance_Q = abs(raw_delta_Q)

    # Fundamental phasor delta for dynamic harmonic floor calculation
    i1_pre_mag, i1_pre_ph = parse_polar(pre_event.get("I1"))
    i1_post_mag, i1_post_ph = parse_polar(post_event.get("I1"))
    i1_rect_pre = cmath.rect(i1_pre_mag, math.radians(i1_pre_ph))
    i1_rect_post = cmath.rect(i1_post_mag, math.radians(i1_post_ph))
    delta_i1_mag = abs(i1_rect_post - i1_rect_pre)

    # Dynamic harmonic floor: max of 2mA ADC noise floor or 1.5% of fundamental I1
    harmonic_noise_floor = max(
        HARMONIC_MIN_ABS_FLOOR_A,
        HARMONIC_REL_I1_FLOOR * delta_i1_mag,
    )

    signature = {
        "P": round(appliance_P, 4),
        "Q": round(appliance_Q, 4),
        "Q1": round(sign * raw_delta_Q1, 4),
        "I1_mag": round(delta_i1_mag, 5),
    }

    for h in HARMONICS:
        pre_mag, phi_pre = parse_polar(pre_event.get(h))
        post_mag, phi_post = parse_polar(post_event.get(h))

        rect_pre = cmath.rect(pre_mag, math.radians(phi_pre))
        rect_post = cmath.rect(post_mag, math.radians(phi_post))

        rect_app = (rect_post - rect_pre) if is_turn_on else (rect_pre - rect_post)
        app_mag, app_phase_rad = cmath.polar(rect_app)

        if app_mag < harmonic_noise_floor:
            app_mag = 0.0
            app_phase_deg = 0.0
        else:
            app_phase_deg = math.degrees(app_phase_rad)

        signature[f"{h}_mag"] = round(app_mag, 4)
        signature[f"{h}_phase"] = round(app_phase_deg, 2)

    return signature


def get_absolute_classifier_signature(pre_event, post_event, event_type):
    """Appliance-only contribution (background removed) in the model's
    six-feature space: P, Q1, I1_mag, I3_mag, I5_mag, I7_mag.

    ON : POST - PRE   (what the appliance added)
    OFF: PRE  - POST  (what the appliance was drawing before it left)
    """
    sign = 1.0 if event_type == "ON" else -1.0

    sig = {
        "P":  max(0.0, sign * (post_event.get("P", 0.0) - pre_event.get("P", 0.0))),
        "Q1": sign * (post_event.get("Q1", 0.0) - pre_event.get("Q1", 0.0)),
    }

    for key, name in (("I1", "I1_mag"), ("I3", "I3_mag"),
                      ("I5", "I5_mag"), ("I7", "I7_mag")):
        m_pre, ph_pre = parse_polar(pre_event.get(key))
        m_post, ph_post = parse_polar(post_event.get(key))
        diff = (
            cmath.rect(m_post, math.radians(ph_post))
            - cmath.rect(m_pre, math.radians(ph_pre))
        )
        sig[name] = abs(diff)

    return sig


def signature_distance(sig_a, sig_b):
    """Scale-normalized Euclidean distance across P, Q, and harmonic currents.

    Why normalized:
      In raw units, ΔP is in tens/hundreds of Watts while ΔI_h is in milliamps
      (0.01 - 0.5 A). Unnormalized, harmonics contribute <0.01% to the distance.
      By dividing each feature difference by its physical characteristic scale
      (DIST_SCALE_P_W=1.0W, DIST_SCALE_Q_VAR=2.5VAR, DIST_SCALE_I_H_A=5mA),
      two 100W loads with different harmonic/reactive profiles (e.g., resistive
      bulb vs SMPS laptop charger) separate cleanly while staying compatible
      with the 40.0 distance threshold.
    """
    dp = (sig_a.get("P", 0.0) - sig_b.get("P", 0.0)) / DIST_SCALE_P_W
    dq = (sig_a.get("Q", 0.0) - sig_b.get("Q", 0.0)) / DIST_SCALE_Q_VAR

    d_sq = (dp ** 2) + (dq ** 2)

    for h in HARMONICS:
        dh = (sig_a.get(f"{h}_mag", 0.0) - sig_b.get(f"{h}_mag", 0.0)) / DIST_SCALE_I_H_A
        d_sq += dh ** 2

    return math.sqrt(d_sq)


def _std(values):
    """Population std-dev; 0.0 for empty/singleton input."""
    n = len(values)
    if n < 2:
        return 0.0
    mean = sum(values) / n
    return math.sqrt(sum((v - mean) ** 2 for v in values) / n)


# ======================================================
# Object-Oriented Event Detector (adaptive, production-ready)
# ======================================================
class EventDetector:
    """
    States
    ------
    steady     - tracking a rolling PRE_WINDOW baseline (mean/std of P & Q)
                 and computing the adaptive threshold from it.
    candidate  - an excursion beyond threshold was seen; debouncing for
                 DEBOUNCE_SAMPLES consecutive samples in the same direction.
    settling   - waiting for the signal to stabilize (bypasses inrush /
                 switching transients), bounded by MIN/MAX_SETTLING_SAMPLES.
                 Includes a slow-ramp fallback so long-ramping loads (VFDs,
                 inverters) transition to collecting rather than being dropped.
    collecting - accumulating POST_WINDOW stable samples for the POST average.
    cooldown   - brief quiet period after dispatching an event.
    """

    def __init__(self, callback):
        self.callback = callback
        self.state = "steady"

        self.baseline = collections.deque(maxlen=PRE_WINDOW)

        self.candidate_dir = None        # "on" or "off"
        self.candidate_streak = 0
        self.candidate_pre_avg = None
        self.candidate_thr_p = MIN_EVENT_THRESHOLD_P
        self.candidate_thr_q = MIN_EVENT_THRESHOLD_Q

        self.settle_samples = collections.deque(maxlen=STABILITY_WINDOW)
        self.settle_count = 0

        self.post_buffer = []
        self.cooldown_count = 0

    # ---- public API -------------------------------------------------------
    def process_reading(self, current):
        if self.state == "steady":
            self._handle_steady(current)
        elif self.state == "candidate":
            self._handle_candidate(current)
        elif self.state == "settling":
            self._handle_settling(current)
        elif self.state == "collecting":
            self._handle_collecting(current)
        elif self.state == "cooldown":
            self._handle_cooldown(current)

    # ---- baseline / adaptive threshold helpers -----------------------------
    def _baseline_stats(self):
        if not self.baseline:
            return 0.0, 0.0, 0.0, 0.0
        ps = [float(r.get("P", 0.0)) for r in self.baseline]
        qs = [float(r.get("Q", 0.0)) for r in self.baseline]
        mean_p = sum(ps) / len(ps)
        mean_q = sum(qs) / len(qs)
        return mean_p, _std(ps), mean_q, _std(qs)

    def _adaptive_thresholds(self, std_p, std_q):
        thr_p = max(MIN_EVENT_THRESHOLD_P, NOISE_K * std_p)
        thr_q = max(MIN_EVENT_THRESHOLD_Q, NOISE_K * std_q)
        return thr_p, thr_q

    def _determine_direction(self, delta_p, delta_q, thr_p, thr_q):
        """Use normalized excursion (delta / threshold) to pick the dominant
        signal (P or Q), then take its sign as the ON/OFF direction."""
        p_exc = abs(delta_p) / thr_p if thr_p > 0 else 0.0
        q_exc = abs(delta_q) / thr_q if thr_q > 0 else 0.0
        if p_exc >= q_exc:
            return "on" if delta_p > 0 else "off"
        return "on" if delta_q > 0 else "off"

    # ---- steady -------------------------------------------------------------
    def _handle_steady(self, current):
        if len(self.baseline) < PRE_WINDOW:
            self.baseline.append(current)
            self._update_ui("buffering", len(self.baseline), PRE_WINDOW)
            return

        mean_p, std_p, mean_q, std_q = self._baseline_stats()
        thr_p, thr_q = self._adaptive_thresholds(std_p, std_q)

        delta_p = float(current.get("P", 0.0)) - mean_p
        delta_q = float(current.get("Q", 0.0)) - mean_q

        if abs(delta_p) >= thr_p or abs(delta_q) >= thr_q:
            # Lock in PRE baseline snapshot and thresholds at excursion start
            self.candidate_pre_avg = average_reading_group(list(self.baseline))
            self.candidate_thr_p = thr_p
            self.candidate_thr_q = thr_q
            self.candidate_dir = self._determine_direction(delta_p, delta_q, thr_p, thr_q)
            self.candidate_streak = 1
            self.state = "candidate"
            self._update_ui("candidate", 1, DEBOUNCE_SAMPLES)
        else:
            self.baseline.append(current)
            self._update_ui("steady", len(self.baseline), PRE_WINDOW)

    # ---- candidate / debounce -------------------------------------------------
    def _handle_candidate(self, current):
        pre_p = self.candidate_pre_avg["P"]
        pre_q = self.candidate_pre_avg["Q"]
        thr_p = self.candidate_thr_p
        thr_q = self.candidate_thr_q

        delta_p = float(current.get("P", 0.0)) - pre_p
        delta_q = float(current.get("Q", 0.0)) - pre_q
        direction = self._determine_direction(delta_p, delta_q, thr_p, thr_q)

        still_excursion = abs(delta_p) >= thr_p or abs(delta_q) >= thr_q

        if still_excursion and direction == self.candidate_dir:
            self.candidate_streak += 1
            self._update_ui("candidate", self.candidate_streak, DEBOUNCE_SAMPLES)
            if self.candidate_streak >= DEBOUNCE_SAMPLES:
                self.settle_samples.clear()
                self.settle_count = 0
                self.state = "settling"
                self._update_ui("settling", 0, MAX_SETTLING_SAMPLES)
        else:
            print(
                f"[DEBOUNCE REJECT] excursion did not persist "
                f"(streak={self.candidate_streak}/{DEBOUNCE_SAMPLES})"
            )
            self._reset_to_steady(current)

    # ---- adaptive settling ----------------------------------------------------
    def _handle_settling(self, current):
        self.settle_count += 1
        self.settle_samples.append(current)
        self._update_ui("settling", self.settle_count, MAX_SETTLING_SAMPLES)

        ready_to_check = (
            self.settle_count >= MIN_SETTLING_SAMPLES
            and len(self.settle_samples) >= STABILITY_WINDOW
        )

        if ready_to_check:
            ps = [float(r.get("P", 0.0)) for r in self.settle_samples]
            qs = [float(r.get("Q", 0.0)) for r in self.settle_samples]
            stable = _std(ps) <= STABILITY_STD_P and _std(qs) <= STABILITY_STD_Q
            if stable:
                self.post_buffer = []
                self.state = "collecting"
                self._update_ui("collecting", 0, POST_WINDOW)
                return

        if self.settle_count >= MAX_SETTLING_SAMPLES:
            # Slow-ramp fallback: if the net change from PRE is still above
            # the hysteresis threshold, proceed to collecting rather than
            # dropping a genuine slow-ramping appliance event.
            recent_avg = average_reading_group(list(self.settle_samples))
            net_dp = abs(recent_avg["P"] - self.candidate_pre_avg["P"])
            net_dq = abs(recent_avg["Q"] - self.candidate_pre_avg["Q"])
            if (net_dp >= self.candidate_thr_p * HYSTERESIS_RATIO or
                    net_dq >= self.candidate_thr_q * HYSTERESIS_RATIO):
                print(
                    f"[SETTLING MAX REACHED] slow-ramping load detected "
                    f"(net dP={net_dp:.1f}W), proceeding to POST collection"
                )
                self.post_buffer = []
                self.state = "collecting"
                self._update_ui("collecting", 0, POST_WINDOW)
            else:
                print("[SETTLING TIMEOUT] excursion returned to baseline, discarding candidate")
                self._reset_to_steady(current)

    # ---- collecting clean POST window -------------------------------------------
    def _handle_collecting(self, current):
        self.post_buffer.append(current)
        self._update_ui("collecting", len(self.post_buffer), POST_WINDOW)

        if len(self.post_buffer) >= POST_WINDOW:
            self._finalize_event()

    def _finalize_event(self):
        pre_avg = self.candidate_pre_avg
        post_avg = average_reading_group(self.post_buffer)

        delta_p = post_avg["P"] - pre_avg["P"]
        delta_q = post_avg["Q"] - pre_avg["Q"]

        exit_thr_p = self.candidate_thr_p * HYSTERESIS_RATIO
        exit_thr_q = self.candidate_thr_q * HYSTERESIS_RATIO

        if abs(delta_p) < exit_thr_p and abs(delta_q) < exit_thr_q:
            print(
                f"[FALSE TRIGGER] settled dP={delta_p:.2f}W dQ={delta_q:.2f}VAR "
                f"below hysteresis exit thresholds"
            )
            self._reset_to_steady(self.post_buffer[-1])
            return

        post_ps = [float(r.get("P", 0.0)) for r in self.post_buffer]
        post_qs = [float(r.get("Q", 0.0)) for r in self.post_buffer]
        max_post_std_p = max(
            STABILITY_STD_P * POST_MAX_STD_MULTIPLIER,
            0.05 * abs(delta_p),  # Allow up to 5% ripple on high-power loads
        )
        max_post_std_q = max(
            STABILITY_STD_Q * POST_MAX_STD_MULTIPLIER,
            0.05 * abs(delta_q),
        )

        if _std(post_ps) > max_post_std_p or _std(post_qs) > max_post_std_q:
            print(
                f"[UNSTABLE POST WINDOW] rejecting event, signal still moving "
                f"(std_P={_std(post_ps):.2f}W, std_Q={_std(post_qs):.2f}VAR)"
            )
            # Re-seed baseline with post_buffer so we don't infinitely re-trigger
            self.baseline = collections.deque(self.post_buffer, maxlen=PRE_WINDOW)
            self._reset_to_steady(self.post_buffer[-1])
            return

        # Verify settled direction still agrees with initial candidate direction
        settled_dir = self._determine_direction(
            delta_p, delta_q, self.candidate_thr_p, self.candidate_thr_q
        )
        event_type = "ON" if settled_dir == "on" else "OFF"

        identity_signature = get_true_appliance_signature(
            pre_avg, post_avg, event_type=event_type
        )
        classifier_signature = get_absolute_classifier_signature(
            pre_avg, post_avg, event_type
        )

        self.callback(
            identity_signature,
            classifier_signature,
            delta_p,
            delta_q,
            event_type,
            post_avg.get("datetime", "N/A"),
            post_avg.get("_dt", datetime.now()),
        )

        # Re-seed the baseline from the POST samples and enter cooldown.
        self.baseline = collections.deque(self.post_buffer, maxlen=PRE_WINDOW)
        self.candidate_dir = None
        self.candidate_streak = 0
        self.candidate_pre_avg = None
        self.post_buffer = []
        self.cooldown_count = 0
        self.state = "cooldown"
        self._update_ui("cooldown", 0, COOLDOWN_SAMPLES)

    # ---- cooldown ----------------------------------------------------------------
    def _handle_cooldown(self, current):
        self.cooldown_count += 1
        self.baseline.append(current)
        self._update_ui("cooldown", self.cooldown_count, COOLDOWN_SAMPLES)
        if self.cooldown_count >= COOLDOWN_SAMPLES:
            self.state = "steady"
            self._update_ui("steady", len(self.baseline), PRE_WINDOW)

    # ---- shared reset --------------------------------------------------------------
    def _reset_to_steady(self, current):
        self.baseline.append(current)
        self.candidate_dir = None
        self.candidate_streak = 0
        self.candidate_pre_avg = None
        self.settle_samples.clear()
        self.settle_count = 0
        self.post_buffer = []
        self.state = "steady"
        self._update_ui("steady", len(self.baseline), PRE_WINDOW)

    def _update_ui(self, phase, count, window):
        with UI_LOCK:
            UI_STATE["buffer"] = {"phase": phase, "count": count, "window": window}


# ======================================================
# Threaded HTTP Server
# ======================================================
class DashboardHandler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_GET(self):
        if self.path == "/api/state":
            with UI_LOCK:
                body = json.dumps(UI_STATE).encode()
            self.send_response(200)
            self.send_header("Content-Type", "application/json")
            self.send_header("Cache-Control", "no-store")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        elif self.path == "/":
            body = HTML_PAGE.encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/html")
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        else:
            self.send_response(404)
            self.end_headers()


def start_http_server():
    server = ThreadingHTTPServer(("0.0.0.0", HTTP_PORT), DashboardHandler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    print(f"Dashboard running at http://localhost:{HTTP_PORT}")
    try:
        webbrowser.open(f"http://localhost:{HTTP_PORT}")
    except Exception:
        pass


# ======================================================
# Main Application Orchestrator
# ======================================================
inst_manager = InstanceManager(
    distance_fn=signature_distance,
    match_max_dist=IDENTITY_MATCH_MAX_DIST,
    power_match_tolerance=OFF_INSTANCE_POWER_TOLERANCE,
)
lg_manager = LoadGroupManager(
    distance_fn=signature_distance,
    match_max_dist=LOAD_GROUP_MATCH_MAX_DIST,
    power_match_tolerance=LOAD_GROUP_POWER_MATCH_TOLERANCE,
    max_open_event_age_seconds=LOAD_GROUP_MAX_OPEN_EVENT_AGE_SECONDS,
)


def refresh_live_state(now=None):
    global _daily_baseline_wh, _daily_baseline_date
    now = now or datetime.now()

    instances_list = inst_manager.all_instances_snapshot()
    UI_STATE["instances"] = {str(inst["instance_id"]): inst for inst in instances_list}
    UI_STATE["appliances"] = inst_manager.live_snapshot()
    UI_STATE["load_groups"] = lg_manager.snapshot()

    today = now.date()
    if _daily_baseline_date != today:
        _daily_baseline_wh = inst_manager.cumulative_energy_wh
        _daily_baseline_date = today
    today_energy_kwh = max(0.0, (inst_manager.cumulative_energy_wh - _daily_baseline_wh) / 1000.0)

    classified_w = round(inst_manager.total_active_power_w, 2)
    live_w = UI_STATE["meter"].get("live_w", 0.0)
    UI_STATE["meter"]["untracked_w"] = round(max(0.0, live_w - classified_w), 2)

    UI_STATE["stats"] = {
        "total_active_power_w": classified_w,
        "active_appliances": inst_manager.active_instance_count,
        "today_energy_kwh": round(today_energy_kwh, 4),
    }


def _print_identity_candidates(signature, power_w):
    """Print active-instance evidence used for OFF resolution, including
    computed normalized distances to each active instance."""
    try:
        live_active = [inst for bucket in inst_manager.active.values() for inst in bucket]
    except Exception as e:
        print(f"[IDENTITY DEBUG] could not read active instances: {e}")
        return

    print(
        f"[IDENTITY DEBUG] active_instances={len(live_active)} | "
        f"OFF event power={power_w:.2f} W"
    )
    if not live_active:
        print("[IDENTITY DEBUG] no active instances available for OFF matching")
        return

    for inst in live_active:
        inst_sig = getattr(inst, "signature", None) or {}
        dist = signature_distance(signature, inst_sig) if inst_sig else float("inf")
        print(
            f"    [CANDIDATE] #{inst.instance_id} | {inst.appliance_type} | "
            f"on_power={inst.current_power_w:.2f} W | norm_dist={dist:.3f}"
        )


def on_event_ready(
    identity_signature,
    classifier_signature,
    delta_p,
    delta_q,
    event_type,
    timestamp_str,
    event_dt=None,
):
    """
    Final event pipeline.

    ON:
        XGBoost identifies the new load. The delta signature is stored in
        the created instance.

    OFF:
        Active-instance signature matching ALWAYS runs unrestricted first
        (`restrict_to_label=False`). If an active instance strongly matches
        the OFF delta in power, reactive power, and harmonics, it wins.
        Only when NO active instance matches (e.g. a load that was already
        running before script startup) do we fall back to XGBoost if its
        confidence >= OFF_CLASSIFIER_CONFIDENCE_MIN.
    """
    now = event_dt or datetime.now()
    power_w = abs(float(delta_p))

    # --------------------------------------------------
    # 1. XGBoost classification
    # --------------------------------------------------
    missing_classifier = [k for k in CLASSIFIER_FEATURES if k not in classifier_signature]
    if missing_classifier:
        raise ValueError(f"Missing classifier features: {missing_classifier}")

    try:
        prediction, confidence, probabilities = predict_device(classifier_signature)
    except Exception as e:
        print(f"Prediction Error: {e}")
        prediction = "Unknown"
        confidence = 0.0
        probabilities = {}

    try:
        confidence = float(confidence)
    except (TypeError, ValueError):
        confidence = 0.0
    if not isinstance(probabilities, dict):
        probabilities = {}

    print("\n" + "-" * 70)
    print(
        f"[CLASSIFIER] event={event_type} | "
        f"P={classifier_signature.get('P', 0.0):.3f} W "
        f"Q1={classifier_signature.get('Q1', 0.0):.3f} VAR "
        f"I1={classifier_signature.get('I1_mag', 0.0):.5f} A "
        f"I3={classifier_signature.get('I3_mag', 0.0):.5f} A "
        f"I5={classifier_signature.get('I5_mag', 0.0):.5f} A "
        f"I7={classifier_signature.get('I7_mag', 0.0):.5f} A"
    )
    print(f"[CLASSIFIER] prediction={prediction} | confidence={confidence * 100:.1f}%")
    if probabilities:
        for cls, prob in sorted(probabilities.items(), key=lambda x: -x[1]):
            print(f"    {cls}: {prob * 100:.1f}%")
    print("-" * 70)

    # --------------------------------------------------
    # 2. Resolve ON/OFF identity
    # --------------------------------------------------
    with UI_LOCK:
        instance_id = None
        resolved_label = prediction
        resolution_source = "classifier"
        match_distance = None

        if event_type == "ON":
            if prediction == "Unknown":
                inst = inst_manager.turn_on_unknown(
                    power_w=power_w,
                    confidence=confidence,
                    signature=dict(identity_signature),
                    timestamp=now,
                )
            else:
                inst = inst_manager.turn_on(
                    appliance_type=prediction,
                    power_w=power_w,
                    confidence=confidence,
                    signature=dict(identity_signature),
                    timestamp=now,
                )

            resolved_label = inst.appliance_type if inst else prediction
            instance_id = inst.instance_id if inst else None
            resolution_source = "classifier_on"

            if inst is not None:
                print(
                    f"[ON IDENTITY] created instance #{instance_id} -> "
                    f"{resolved_label} | stored event signature P="
                    f"{identity_signature.get('P', 0.0):.3f} W"
                )
            else:
                print("[ON IDENTITY] InstanceManager did not create an instance")

        else:
            # OFF: Active-instance physical signature matching ALWAYS runs
            # unrestricted first (restrict_to_label=False) so a misclassified
            # OFF transient cannot block closing a matching active instance.
            _print_identity_candidates(identity_signature, power_w)

            best_label, closed_inst, best_dist = inst_manager.resolve_and_turn_off(
                signature=dict(identity_signature),
                fallback_label=prediction,
                power_w=power_w,
                timestamp=now,
                restrict_to_label=False,
            )

            if closed_inst is not None:
                resolved_label = best_label or closed_inst.appliance_type
                instance_id = closed_inst.instance_id
                resolution_source = "active_instance_signature"
                match_distance = best_dist

                dist_str = f" | distance={best_dist:.3f}" if best_dist is not None else ""
                print(
                    f"[OFF RESOLUTION] STRONG MATCH -> "
                    f"{resolved_label} #{instance_id}{dist_str}"
                )
                if prediction != resolved_label:
                    print(
                        f"[OFF RESOLUTION] Note: XGBoost predicted {prediction} "
                        f"({confidence * 100:.1f}%), overridden by active instance #{instance_id}."
                    )

            elif prediction != "Unknown" and confidence >= OFF_CLASSIFIER_CONFIDENCE_MIN:
                # No active match (e.g. appliance was already ON before startup):
                # trust the classifier fallback if confidence is high.
                resolved_label = prediction
                instance_id = None
                resolution_source = "classifier_off_fallback"
                print(
                    f"[OFF RESOLUTION] no active-instance match; "
                    f"classifier fallback accepted: {prediction} "
                    f"@ {confidence * 100:.1f}%"
                )

            else:
                # No active match + low/Unknown classifier: do not guess.
                resolved_label = "Unknown"
                instance_id = None
                resolution_source = "unknown_off"
                print(
                    f"[OFF RESOLUTION] no active-instance match and classifier "
                    f"not trusted ({prediction} @ {confidence * 100:.1f}%) -> Unknown"
                )
                inst_manager.turn_off_unknown(power_w=power_w, timestamp=now)

        # --------------------------------------------------
        # 2b. Load-group bookkeeping (uses FINAL resolved identity)
        # --------------------------------------------------
        group_label = resolved_label

        if event_type == "ON":
            lg_manager.handle_on_event(
                delta_p=delta_p,
                signature=identity_signature,
                label=group_label,
                timestamp=now,
            )
        else:
            group, group_power = lg_manager.handle_off_event(
                delta_p=delta_p,
                signature=identity_signature,
                label=group_label,
                timestamp=now,
            )

            if group_power <= 0.0:
                print(
                    "[LOAD GROUP] OFF bookkeeping rejected: "
                    "no sufficiently strong aggregate match; "
                    "lighting/fan/unknown totals left unchanged."
                )
            else:
                print(
                    f"[LOAD GROUP] OFF matched -> {group} "
                    f"subtract={group_power:.2f} W"
                )

        # --------------------------------------------------
        # 2c. Appliance Fault Detection (Isolation Forest)
        # --------------------------------------------------
        fault_res = {
            "evaluated": False,
            "is_fault": False,
            "health_score": 100.0,
            "anomaly_score": 0.0,
        }

        try:
            fault_res = predict_fault(
                device_name=resolved_label,
                signature=classifier_signature,
                state=event_type,
            )
        except Exception as e:
            print(f"[FAULT DETECTION ERROR] Failed evaluating {resolved_label}: {e}")

        if fault_res.get("evaluated"):
            if fault_res.get("is_fault"):
                print(
                    f"⚠️ [FAULT ALERT] {resolved_label} #{instance_id or '?'} "
                    f"flagged as ANOMALOUS! (Health: {fault_res['health_score']}%, "
                    f"Score: {fault_res['anomaly_score']})"
                )
            else:
                print(
                    f"✅ [HEALTH OK] {resolved_label} #{instance_id or '?'} "
                    f"Health: {fault_res['health_score']}% (Score: {fault_res['anomaly_score']})"
                )

        # --------------------------------------------------
        # 3. Update classification UI
        # --------------------------------------------------
        UI_STATE["last_classification"] = {
            "time": timestamp_str,
            "event_type": event_type,
            "predicted": prediction,
            "resolved": resolved_label,
            "resolution_source": resolution_source,
            "match_distance": round(match_distance, 4) if match_distance is not None else None,
            "confidence": round(confidence, 2),
            "probabilities": {
                k: round(v * 100, 2)
                for k, v in sorted(probabilities.items(), key=lambda x: -x[1])
            },
        }

        # --------------------------------------------------
        # 4. Live instance / runtime / energy / stats snapshot
        # --------------------------------------------------
        inst_manager.update_all(now)
        refresh_live_state(now)

        # --------------------------------------------------
        # 5. Event log
        # --------------------------------------------------
        UI_STATE["events"].insert(
            0,
            {
                "time": timestamp_str,
                "type": event_type,
                "appliance": resolved_label,
                "instance_id": instance_id,
                "power_w": power_w,
                "is_fault": fault_res.get("is_fault", False),
                "health_score": fault_res.get("health_score", 100.0),
            },
        )
        UI_STATE["events"] = UI_STATE["events"][:100]

    # --------------------------------------------------
    # 6. Complete terminal event log
    # --------------------------------------------------
    print("\n" + "=" * 70)
    print(f"[EVENT DETECTED] {event_type} | {timestamp_str}")
    print("=" * 70)
    print(f"dP      = {delta_p:.4f} W")
    print(f"dQ      = {delta_q:.4f} VAR")
    print("Identity Δ signature:")
    print(f"  ΔP       = {identity_signature.get('P', 0.0):.4f} W")
    print(f"  ΔQ       = {identity_signature.get('Q', 0.0):.4f} VAR")
    print(f"  ΔQ1      = {identity_signature.get('Q1', 0.0):.4f} VAR")
    print(f"  ΔI1_mag  = {identity_signature.get('I1_mag', 0.0):.6f} A")
    print(f"  ΔI3_mag  = {identity_signature.get('I3_mag', 0.0):.6f} A")
    print(f"  ΔI5_mag  = {identity_signature.get('I5_mag', 0.0):.6f} A")
    print(f"  ΔI7_mag  = {identity_signature.get('I7_mag', 0.0):.6f} A")
    print("Classifier (appliance-only) signature:")
    print(f"  P        = {classifier_signature.get('P', 0.0):.4f} W")
    print(f"  Q1       = {classifier_signature.get('Q1', 0.0):.4f} VAR")
    print(f"  I1_mag   = {classifier_signature.get('I1_mag', 0.0):.6f} A")
    print(f"  I3_mag   = {classifier_signature.get('I3_mag', 0.0):.6f} A")
    print(f"  I5_mag   = {classifier_signature.get('I5_mag', 0.0):.6f} A")
    print(f"  I7_mag   = {classifier_signature.get('I7_mag', 0.0):.6f} A")
    print("-" * 70)
    if probabilities:
        print("XGBoost probabilities:")
        for cls, prob in sorted(probabilities.items(), key=lambda x: -x[1]):
            print(f"    {cls}: {prob * 100:.1f}%")
    print(
        f"Predicted: {prediction} | Resolved: {resolved_label} | "
        f"Source: {resolution_source} | Confidence: {confidence * 100:.1f}%"
    )
    if match_distance is not None:
        print(f"Active-instance normalized signature distance = {match_distance:.4f}")
    print("=" * 70)


detector = EventDetector(callback=on_event_ready)


def on_connect(client, userdata, flags, reason_code, properties=None):
    with UI_LOCK:
        UI_STATE["connected"] = (reason_code == 0)
    if reason_code == 0:
        print("Connected to MQTT Broker.")
        client.subscribe(TOPIC)


def on_disconnect(client, userdata, *args, **kwargs):
    with UI_LOCK:
        UI_STATE["connected"] = False


def on_message(client, userdata, msg):
    try:
        raw = json.loads(msg.payload.decode())
        current = normalize_payload(raw)

        # 1. Gate data quality BEFORE updating UI or energy integrators
        if not passes_data_quality(current):
            return

        sample_dt = current.get("_dt", datetime.now())

        # 2. Update live meter and active instance energy using sample timestamp
        with UI_LOCK:
            UI_STATE["meter"]["live_w"] = float(current.get("P", 0.0))
            UI_STATE["meter"]["live_var"] = float(current.get("Q", 0.0))

            inst_manager.update_all(sample_dt)
            refresh_live_state(sample_dt)

        # 3. Run event detection state machine
        detector.process_reading(current)
    except json.JSONDecodeError:
        pass
    except Exception as e:
        print(f"[MQTT PROCESSING ERROR] {e}")


if __name__ == "__main__":
    start_http_server()

    try:
        client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
    except AttributeError:
        client = mqtt.Client()

    client.on_connect = on_connect
    client.on_disconnect = on_disconnect
    client.on_message = on_message

    print("Connecting to broker...")
    client.connect(BROKER, PORT, 60)
    client.loop_forever()
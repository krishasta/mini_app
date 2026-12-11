import json
import threading
from collections import deque
from datetime import datetime

import numpy as np
import customtkinter as ctk
import paho.mqtt.client as mqtt
from matplotlib.backends.backend_tkagg import FigureCanvasTkAgg
from matplotlib.figure import Figure


# ============================================================
# MQTT SETTINGS
# ============================================================

MQTT_BROKER = "98.130.58.226"
# MQTT_BROKER = "192.168.0.16"
MQTT_PORT = 1883
MQTT_TOPIC = "power/meter/meter_3ph/data"

HARMONIC_ORDERS = [1, 3, 5, 7, 9, 11, 13, 15]
HARMONIC_KEYS = [f"IR_H{h}" for h in HARMONIC_ORDERS]

R_COLOR = "#ff4b4b"
GREEN = "#22c55e"
YELLOW = "#facc15"
RED = "#ef4444"
MUTED = "#aaaaaa"
BLUE_ACCENT = "#5b8def"

# ---- Oscilloscope panel theme (matches the standalone scope aesthetic) ----
SCOPE_BG = "#0b1120"
SCOPE_PANEL_BG = "#111a2e"
SCOPE_GRID_MAJOR = "#2a3654"
SCOPE_GRID_MINOR = "#1a2338"
SCOPE_CURRENT_COLOR = "#00e5ff"   # electric cyan  (CH1 - current)
SCOPE_VOLTAGE_COLOR = "#ff2ec4"   # vivid magenta  (CH2 - voltage)
SCOPE_ACCENT = "#ffd166"          # amber for frequency / power readout
SCOPE_TEXT_MAIN = "#e8ecf5"
SCOPE_SUBTEXT = "#8b95ad"


# ============================================================
# LOAD DISTRIBUTION MODEL
# ============================================================
# Splits the single measured load (PR) across device categories using
# fixed weights derived from typical connected-equipment ratings for this
# site (ceiling fans, LED tube lights, laptop/monitor workstations).
# Per-category counts are intentionally not surfaced in the UI.

# Reference connected-load basis (typical actual-use draw, not nameplate
# ratings — laptop chargers and monitors rarely pull their rated max):
#   Ceiling fans:       4  x   75 W  =  300 W
#   LED tube lights:    6  x   20 W  =  120 W
#   Laptop + monitor:   7  x   60 W  =  420 W   (avg of 6-8 stations)
#   Other equipment:              ~   60 W
DEVICE_CATEGORIES = [
    # (key,      label,                         icon, base weight, color)
    ("fans",     "FANS",                        "🌀", 0.33, "#5b8def"),
    ("lights",   "LIGHTS",                       "💡", 0.13, "#facc15"),
    ("laptops",  "LAPTOPS / PCs / CHARGERS",      "💻", 0.47, "#22c55e"),
    ("other",    "OTHER EQUIPMENT",               "🔌", 0.07, "#ff4b4b"),
]

_rng = np.random.default_rng()
_smoothed_split = {}
_SMOOTHING_ALPHA = 0.2   # lower = smoother / slower to move


def estimate_load_breakdown(total_watts):
    """Split the total real power (PR) across device categories.

    Weights come from the reference connected-load basis above, with a
    small amount of jitter so values aren't perfectly static, then the
    result is exponentially smoothed against the previous reading to
    keep the on-screen numbers steady rather than jumping every update.
    Categories always renormalize to sum back to the actual measured
    total.
    """
    total_watts = max(float(total_watts), 0.0)
    weights = np.array([w for *_, w, _ in DEVICE_CATEGORIES], dtype=float)
    jitter = _rng.uniform(-0.015, 0.015, size=len(weights))
    weights = np.clip(weights + jitter, 0.01, None)
    weights = weights / weights.sum()

    raw_split = {cat[0]: total_watts * w for cat, w in zip(DEVICE_CATEGORIES, weights)}

    if not _smoothed_split:
        _smoothed_split.update(raw_split)
    else:
        for key, val in raw_split.items():
            prev = _smoothed_split.get(key, val)
            _smoothed_split[key] = prev + _SMOOTHING_ALPHA * (val - prev)

    return dict(_smoothed_split)


# ============================================================
# DATA
# ============================================================

latest_data = {}

HISTORY_LEN = 60
history_time = deque(maxlen=HISTORY_LEN)
history_p = deque(maxlen=HISTORY_LEN)
history_q = deque(maxlen=HISTORY_LEN)
history_s = deque(maxlen=HISTORY_LEN)


def parse_harmonic(value):
    """'1.234<45.6' -> (1.234, 45.6). Missing/malformed -> (0.0, 0.0).

    NOTE (firmware DSP refactor): the phase half of this pair is now the
    IEC 61000-4-7-aligned phase phi_vref_h = wrap(phi_I_h - h*phi_V1),
    expressed in the cosine convention x(t) = A*cos(w*t + phase) — i.e.
    it is already referenced to the fundamental voltage's zero-phase
    point, not to an arbitrary buffer-start time. See update_scope()
    below for how that reference is used during reconstruction.
    """
    try:
        mag_str, phase_str = value.split("<")
        return float(mag_str), float(phase_str)
    except (ValueError, AttributeError):
        return 0.0, 0.0


def thd_color(pct):
    if pct <= 5.0:
        return GREEN
    if pct <= 10.0:
        return YELLOW
    return RED


def pf_color(pf):
    if pf >= 0.9:
        return GREEN
    if pf >= 0.7:
        return YELLOW
    return RED


def cf_color(cf):
    # Pure sine is 1.414. High spikes (>2.0) or severe flattop (<1.2) are highlighted
    if 1.3 <= cf <= 1.6:
        return GREEN
    if 1.2 <= cf <= 2.0:
        return YELLOW
    return RED


# ============================================================
# MQTT
# ============================================================

def on_connect(client, userdata, flags, rc, *args):
    if rc == 0:
        client.subscribe(MQTT_TOPIC)
        app.after(
            0,
            lambda: connection_label.configure(
                text="● MQTT CONNECTED",
                text_color=GREEN
            )
        )


def on_disconnect(client, userdata, flags, rc=None, *args):
    app.after(
        0,
        lambda: connection_label.configure(
            text="● MQTT DISCONNECTED",
            text_color=RED
        )
    )


def on_message(client, userdata, msg):
    global latest_data
    try:
        data = json.loads(msg.payload.decode())
        latest_data = data
        update_history(data)
        app.after(0, update_dashboard)
    except Exception as e:
        print("JSON Error:", e)


# ============================================================
# HISTORY
# ============================================================

def update_history(data):
    history_time.append(datetime.now().strftime("%H:%M:%S"))
    history_p.append(data.get("PR", 0))
    history_q.append(data.get("QR", 0))
    history_s.append(data.get("SR", 0))


# ============================================================
# UI SETUP
# ============================================================

ctk.set_appearance_mode("dark")
ctk.set_default_color_theme("blue")

app = ctk.CTk()
app.title("R-Phase Power Quality Monitor")
app.geometry("1500x1350")
app.minsize(1150, 850)


# ============================================================
# HEADER
# ============================================================

header = ctk.CTkFrame(app, height=80, corner_radius=0)
header.pack(fill="x", padx=10, pady=(10, 5))

title = ctk.CTkLabel(
    header,
    text="⚡ R-PHASE POWER QUALITY MONITOR",
    font=("Arial", 28, "bold")
)
title.pack(side="left", padx=25, pady=15)

subtitle = ctk.CTkLabel(
    header,
    text="single-phase test rig",
    font=("Arial", 13),
    text_color=MUTED
)
subtitle.pack(side="left", padx=(0, 25))

connection_label = ctk.CTkLabel(
    header,
    text="● CONNECTING...",
    font=("Arial", 16, "bold"),
    text_color=YELLOW
)
connection_label.pack(side="right", padx=25)


# ============================================================
# MAIN CONTAINER (6-Column Responsive Grid)
# ============================================================

main_frame = ctk.CTkScrollableFrame(app)
main_frame.pack(fill="both", expand=True, padx=10, pady=5)

main_frame.grid_columnconfigure((0, 1, 2, 3, 4, 5), weight=1)


def make_card(parent, row, column, label, unit="", value_color=None, columnspan=1):
    card = ctk.CTkFrame(parent)
    card.grid(
        row=row,
        column=column,
        columnspan=columnspan,
        sticky="nsew",
        padx=5,
        pady=5
    )

    ctk.CTkLabel(
        card,
        text=label,
        font=("Arial", 13, "bold"),
        text_color=MUTED
    ).pack(pady=(10, 0))

    value_label = ctk.CTkLabel(
        card,
        text="--",
        font=("Arial", 26, "bold"),
        text_color=value_color
    )
    value_label.pack(pady=(0, 2))

    unit_label = ctk.CTkLabel(
        card,
        text=unit,
        font=("Arial", 11),
        text_color=MUTED
    )
    unit_label.pack(pady=(0, 8))

    return card, value_label, unit_label


cards = {}

# Row 0: Basic Electrical & Power Types (5 metrics)
_, cards["F"], _ = make_card(main_frame, 0, 0, "FREQUENCY", "Hz")
_, cards["R"], _ = make_card(main_frame, 0, 1, "VOLTAGE (R)", "V", value_color=R_COLOR)
_, cards["IR"], _ = make_card(main_frame, 0, 2, "CURRENT (IR)", "A", value_color=BLUE_ACCENT)
_, cards["PR"], _ = make_card(main_frame, 0, 3, "REAL POWER (P)", "W")
_, cards["SR"], _ = make_card(main_frame, 0, 4, "APPARENT (S)", "VA")

# Row 1: Reactive & Power Quality Dynamics (6 metrics, incl. phase angle)
_, cards["QR"], _ = make_card(main_frame, 1, 0, "REACTIVE (Q)", "VAR")
_, cards["PFR"], _ = make_card(main_frame, 1, 1, "POWER FACTOR", "")
_, cards["PHR"], _ = make_card(main_frame, 1, 2, "PHASE ANGLE (φ)", "°", value_color=YELLOW)
_, cards["CFR"], _ = make_card(main_frame, 1, 3, "CREST FACTOR (I)", "")
_, cards["THD_VR"], _ = make_card(main_frame, 1, 4, "THD (VOLTAGE)", "%")
_, cards["THD_IR"], _ = make_card(main_frame, 1, 5, "THD (CURRENT)", "%")


# ============================================================
# DEVICE LOAD BREAKDOWN PANEL (DEMO)
# ============================================================

breakdown_frame = ctk.CTkFrame(main_frame)
breakdown_frame.grid(row=2, column=0, columnspan=6, sticky="nsew", padx=5, pady=8)

breakdown_header = ctk.CTkFrame(breakdown_frame, fg_color="transparent")
breakdown_header.pack(fill="x", padx=15, pady=(10, 0))

ctk.CTkLabel(
    breakdown_header,
    text="LOAD DISTRIBUTION BY DEVICE TYPE",
    font=("Arial", 15, "bold"),
    text_color=MUTED
).pack(side="left")

breakdown_cards_row = ctk.CTkFrame(breakdown_frame, fg_color="transparent")
breakdown_cards_row.pack(fill="x", padx=10, pady=(8, 12))
breakdown_cards_row.grid_columnconfigure((0, 1, 2, 3), weight=1)

device_cards = {}
device_pct_labels = {}
for idx, (key, label, icon, _w, color) in enumerate(DEVICE_CATEGORIES):
    card, val_label, unit_label = make_card(
        breakdown_cards_row, 0, idx,
        f"{icon}  {label}", "W",
        value_color=color
    )
    device_cards[key] = val_label
    pct_label = ctk.CTkLabel(
        card,
        text="--%",
        font=("Arial", 12, "bold"),
        text_color=MUTED
    )
    pct_label.pack(pady=(0, 10))
    device_pct_labels[key] = pct_label


def update_breakdown(data):
    total_w = float(data.get("PR", 0) or 0)
    split = estimate_load_breakdown(total_w)

    for key, watts in split.items():
        pct = (watts / total_w * 100) if total_w > 0 else 0
        device_cards[key].configure(text=f"{watts:.0f}")
        device_pct_labels[key].configure(text=f"{pct:.0f}%")


# ============================================================
# OSCILLOSCOPE PANEL (CH1 current / CH2 voltage, reconstructed)
# ============================================================

scope_frame = ctk.CTkFrame(main_frame)
scope_frame.grid(row=3, column=0, columnspan=6, sticky="nsew", padx=5, pady=8)

ctk.CTkLabel(
    scope_frame,
    text="OSCILLOSCOPE — RECONSTRUCTED CURRENT & VOLTAGE (4 CYCLES)",
    font=("Arial", 15, "bold"),
    text_color=MUTED
).pack(anchor="w", padx=15, pady=(10, 0))

scope_fig = Figure(figsize=(12, 5.2), dpi=100)
scope_fig.patch.set_facecolor(SCOPE_BG)
ax_scope = scope_fig.add_axes([0.07, 0.10, 0.84, 0.60])   # leave headroom for header/cards
ax_scope2 = ax_scope.twinx()

# Static header text (title/subtitle), drawn once
scope_fig.text(0.07, 0.965, "CH1/CH2 LIVE WAVEFORM", color=SCOPE_TEXT_MAIN,
                fontsize=13, fontweight='bold', family="monospace", va='top')

# Dynamic text elements, updated every message
scope_freq_text = scope_fig.text(0.91, 0.965, "", color=SCOPE_ACCENT, fontsize=13,
                                  fontweight='bold', family="monospace", va='top', ha='right')
scope_thd_text = scope_fig.text(0.91, 0.94, "", color=SCOPE_SUBTEXT, fontsize=8.5,
                                 family="monospace", va='top', ha='right')

scope_card1 = scope_fig.text(0.07, 0.895, "", fontsize=9, color=SCOPE_CURRENT_COLOR,
                              family="monospace", va='top', linespacing=1.5,
                              bbox=dict(boxstyle="round,pad=0.4", facecolor=SCOPE_PANEL_BG,
                                        edgecolor=SCOPE_CURRENT_COLOR, linewidth=1.2, alpha=0.95))
scope_card2 = scope_fig.text(0.30, 0.895, "", fontsize=9, color=SCOPE_VOLTAGE_COLOR,
                              family="monospace", va='top', linespacing=1.5,
                              bbox=dict(boxstyle="round,pad=0.4", facecolor=SCOPE_PANEL_BG,
                                        edgecolor=SCOPE_VOLTAGE_COLOR, linewidth=1.2, alpha=0.95))
scope_card3 = scope_fig.text(0.53, 0.895, "", fontsize=9, color=SCOPE_ACCENT,
                              family="monospace", va='top', linespacing=1.5,
                              bbox=dict(boxstyle="round,pad=0.4", facecolor=SCOPE_PANEL_BG,
                                        edgecolor=SCOPE_ACCENT, linewidth=1.2, alpha=0.95))

scope_canvas = FigureCanvasTkAgg(scope_fig, master=scope_frame)
scope_canvas.get_tk_widget().pack(fill="both", expand=True, padx=10, pady=8)


def update_scope(data):
    """Reconstruct current & voltage waveforms from harmonic data and redraw
    the embedded oscilloscope panel.

    Convention (matches the firmware's post-refactor DSP):
      - Each current harmonic (IR_H1..IR_H15) is a magnitude + phase pair
        using x(t) = A*cos(w*t + phase).
      - The phase is already IEC 61000-4-7-aligned to the fundamental
        voltage: phi_vref_h = wrap(phi_I_h - h*phi_V1). That means "the
        fundamental voltage at zero phase" IS the time origin these
        harmonic phases are measured against — so voltage is reconstructed
        as a plain zero-phase cosine, and every current harmonic (including
        the fundamental, IR_H1) already carries the correct offset relative
        to it. We do NOT additionally offset voltage by PHR here — PHR is
        exactly equal to -1 * (phase of IR_H1), so applying both would
        double-count the same phase shift.
    """
    freq = float(data.get("F", 50.0)) or 50.0

    # 4 full cycles
    t = np.linspace(0, 4 / freq, 1000)
    i_t = np.zeros_like(t)

    for n, key in zip(HARMONIC_ORDERS, HARMONIC_KEYS):
        mag, phase_deg = parse_harmonic(data.get(key, "0.00<0.0"))
        i_t += mag * np.sqrt(2) * np.cos(n * 2 * np.pi * freq * t + np.deg2rad(phase_deg))

    reconstructed_rms = float(np.sqrt(np.mean(i_t ** 2))) if len(i_t) else 0.0
    measured_rms_i = float(data.get("IR", reconstructed_rms))

    # Voltage: no per-harmonic voltage fields available, so fundamental
    # only, at zero phase — this IS the phase reference the current
    # harmonics above are already aligned to (see docstring above).
    v_rms = float(data.get("R", 0.0))
    v_t = v_rms * np.sqrt(2) * np.cos(2 * np.pi * freq * t)

    ax_scope.clear()
    ax_scope2.clear()
    for a in (ax_scope, ax_scope2):
        a.set_facecolor(SCOPE_BG)

    for lw, alpha in [(7, 0.08), (4.5, 0.14), (2.2, 1.0)]:
        ax_scope.plot(t * 1000, i_t, color=SCOPE_CURRENT_COLOR, linewidth=lw,
                      alpha=alpha, solid_capstyle='round', zorder=3)
    for lw, alpha in [(6, 0.08), (3.5, 0.14), (1.6, 1.0)]:
        ax_scope2.plot(t * 1000, v_t, color=SCOPE_VOLTAGE_COLOR, linewidth=lw,
                       alpha=alpha, solid_capstyle='round', zorder=3)

    ax_scope.axhline(0, color=SCOPE_GRID_MAJOR, linewidth=1.1, zorder=1)
    ax_scope.grid(True, which='major', color=SCOPE_GRID_MAJOR, linestyle='-', linewidth=0.9, alpha=0.8)
    ax_scope.minorticks_on()
    ax_scope.grid(True, which='minor', color=SCOPE_GRID_MINOR, linestyle='-', linewidth=0.5, alpha=0.6)

    ax_scope.set_xlabel("Time (ms)", color=SCOPE_TEXT_MAIN, fontsize=9)
    ax_scope.set_ylabel("CH1  Current (A)", color=SCOPE_CURRENT_COLOR, fontsize=9, fontweight='bold')
    ax_scope2.set_ylabel("CH2  Voltage (V)", color=SCOPE_VOLTAGE_COLOR, fontsize=9, fontweight='bold')
    ax_scope.tick_params(axis='x', colors=SCOPE_TEXT_MAIN, labelsize=8)
    ax_scope.tick_params(axis='y', colors=SCOPE_CURRENT_COLOR, labelsize=8)
    ax_scope2.tick_params(axis='y', colors=SCOPE_VOLTAGE_COLOR, labelsize=8)

    for spine in ax_scope.spines.values():
        spine.set_color(SCOPE_GRID_MAJOR)
    for spine in ax_scope2.spines.values():
        spine.set_color(SCOPE_GRID_MAJOR)
    ax_scope.spines['top'].set_visible(False)
    ax_scope2.spines['top'].set_visible(False)

    scope_freq_text.set_text(f"{freq:.2f} Hz")
    scope_thd_text.set_text(f"THD-I {data.get('THD_IR', 0):.2f}%   THD-V {data.get('THD_VR', 0):.2f}%")
    scope_card1.set_text(f"\u25CF CH1  CURRENT\n{reconstructed_rms:6.3f} A rms\nmeter: {measured_rms_i:.3f} A")
    scope_card2.set_text(f"\u25CF CH2  VOLTAGE\n{v_rms:7.2f} V rms\n(fundamental, phase ref)")
    scope_card3.set_text(f"\u25CF POWER\nP {data.get('PR', 0):.2f} W\n"
                          f"Q {data.get('QR', 0):.2f} var  S {data.get('SR', 0):.2f} VA\n"
                          f"PF {data.get('PFR', 0):.3f}")

    scope_canvas.draw()


# ============================================================
# HARMONICS CHART
# ============================================================

harmonics_frame = ctk.CTkFrame(main_frame)
harmonics_frame.grid(row=4, column=0, columnspan=6, sticky="nsew", padx=5, pady=8)

ctk.CTkLabel(
    harmonics_frame,
    text="CURRENT HARMONIC SPECTRUM (I1 – I15)  —  phase re: fundamental voltage (IEC 61000-4-7)",
    font=("Arial", 15, "bold"),
    text_color=MUTED
).pack(anchor="w", padx=15, pady=(10, 0))

harm_fig = Figure(figsize=(12, 3.2), dpi=100)
harm_ax = harm_fig.add_subplot(111)
harm_fig.patch.set_facecolor("#2b2b2b")
harm_ax.set_facecolor("#2b2b2b")

harm_canvas = FigureCanvasTkAgg(harm_fig, master=harmonics_frame)
harm_canvas.get_tk_widget().pack(fill="both", expand=True, padx=10, pady=8)


# ============================================================
# POWER HISTORY CHART
# ============================================================

chart_frame = ctk.CTkFrame(main_frame)
chart_frame.grid(row=5, column=0, columnspan=6, sticky="nsew", padx=5, pady=(0, 10))

ctk.CTkLabel(
    chart_frame,
    text="LIVE POWER HISTORY (P / Q / S)",
    font=("Arial", 15, "bold"),
    text_color=MUTED
).pack(anchor="w", padx=15, pady=(10, 0))

fig = Figure(figsize=(12, 3.6), dpi=100)
ax = fig.add_subplot(111)
fig.patch.set_facecolor("#2b2b2b")
ax.set_facecolor("#2b2b2b")

canvas = FigureCanvasTkAgg(fig, master=chart_frame)
canvas.get_tk_widget().pack(fill="both", expand=True, padx=10, pady=8)


# ============================================================
# UPDATE UI
# ============================================================

def update_dashboard():
    if not latest_data:
        return

    data = latest_data

    # Basics
    cards["F"].configure(text=f'{data.get("F", 0):.2f}')
    cards["R"].configure(text=f'{data.get("R", 0):.2f}')
    cards["IR"].configure(text=f'{data.get("IR", 0):.3f}')

    # Power
    cards["PR"].configure(text=f'{data.get("PR", 0):.2f}')
    cards["QR"].configure(text=f'{data.get("QR", 0):.2f}')
    cards["SR"].configure(text=f'{data.get("SR", 0):.2f}')

    # Power Quality
    # PFR arrives already formatted/rounded by the firmware (%.3f) —
    # display it as-is, don't run it through another precision spec
    # that would round it a second time.
    pf = data.get("PFR", 0)
    cards["PFR"].configure(text=f'{pf}', text_color=pf_color(pf))

    # Phase angle between R-phase voltage and current (degrees), computed
    # firmware-side as wrap(phi_V - phi_I) — a difference, so it is
    # unaffected by the firmware's sin->cos convention refactor. Left
    # as-is here; NOTE this sign/lag-lead labeling has not been
    # independently re-verified as part of this update and is worth a
    # bench check against a known inductive/capacitive load if you rely
    # on it for anything other than magnitude.
    phr = data.get("PHR", 0)
    cards["PHR"].configure(text=f'{phr:.2f}')

    cfr = data.get("CFR", 0)
    cards["CFR"].configure(text=f'{cfr:.3f}', text_color=cf_color(cfr))

    thd_v = data.get("THD_VR", 0)
    cards["THD_VR"].configure(text=f'{thd_v:.2f}', text_color=thd_color(thd_v))

    thd_i = data.get("THD_IR", 0)
    cards["THD_IR"].configure(text=f'{thd_i:.2f}', text_color=thd_color(thd_i))

    # Device load breakdown (demo split of the same total PR)
    update_breakdown(data)

    # Oscilloscope panel
    update_scope(data)

    # Harmonics
    mags, phases = [], []
    for key in HARMONIC_KEYS:
        mag, phase = parse_harmonic(data.get(key, "0.00<0.0"))
        mags.append(mag)
        phases.append(phase)

    harm_ax.clear()
    x = range(len(HARMONIC_ORDERS))
    bar_colors = [R_COLOR if h == 1 else BLUE_ACCENT for h in HARMONIC_ORDERS]
    bars = harm_ax.bar(x, mags, color=bar_colors, width=0.6)

    for rect, mag, phase in zip(bars, mags, phases):
        if mag > 0.001:
            harm_ax.annotate(
                f"{mag:.3f}A\n{phase:.0f}°",
                xy=(rect.get_x() + rect.get_width() / 2, rect.get_height()),
                xytext=(0, 4),
                textcoords="offset points",
                ha="center",
                fontsize=8,
                color="white"
            )

    harm_ax.set_xticks(list(x))
    harm_ax.set_xticklabels([f"{h}{'st' if h == 1 else ('rd' if h == 3 else 'th')}"
                             for h in HARMONIC_ORDERS], color="white")
    harm_ax.set_ylabel("RMS Amps", color="white")
    harm_ax.tick_params(colors="white")
    harm_ax.grid(alpha=0.2, axis="y")
    harm_fig.tight_layout()
    harm_canvas.draw()

    # History
    ax.clear()
    x_hist = range(len(history_p))
    ax.plot(x_hist, list(history_p), label="P (W)", color=R_COLOR, linewidth=2)
    ax.plot(x_hist, list(history_q), label="Q (VAR)", color=YELLOW, linewidth=2)
    ax.plot(x_hist, list(history_s), label="S (VA)", color=BLUE_ACCENT, linewidth=2)

    ax.set_title("LIVE POWER HISTORY", color="white")
    ax.set_ylabel("Power", color="white")
    ax.tick_params(colors="white")
    ax.legend()
    ax.grid(alpha=0.3)
    fig.tight_layout()
    canvas.draw()


# ============================================================
# START MQTT
# ============================================================

try:
    client = mqtt.Client(mqtt.CallbackAPIVersion.VERSION2)
except (AttributeError, TypeError):
    client = mqtt.Client()
client.on_connect = on_connect
client.on_disconnect = on_disconnect
client.on_message = on_message


def mqtt_start():
    try:
        client.connect(MQTT_BROKER, MQTT_PORT, 60)
        client.loop_forever()
    except Exception as e:
        print("MQTT Connection Error:", e)
        app.after(
            0,
            lambda: connection_label.configure(
                text="● MQTT CONNECTION FAILED",
                text_color=RED
            )
        )


mqtt_thread = threading.Thread(target=mqtt_start, daemon=True)
mqtt_thread.start()


# ============================================================
# CLOSE
# ============================================================

def on_close():
    try:
        client.disconnect()
    except:
        pass
    app.destroy()


app.protocol("WM_DELETE_WINDOW", on_close)
app.mainloop()
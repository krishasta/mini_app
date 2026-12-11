"""Improved whole-line CT load-group aggregation for the NILM POC.

Tracks LIGHT/FAN/UNKNOWN aggregate power.  The important rule is that an OFF
event must not subtract power from an arbitrary bucket when its ON event was
never seen or cannot be matched reliably.
"""
from dataclasses import dataclass
from datetime import datetime, timedelta
from typing import Callable, Optional, Dict, Any
import math

LIGHT = "LIGHT"
FAN = "FAN"
UNKNOWN = "UNKNOWN"

# Keys are compared after _normalize_label(), which lowercases and strips
# every non-alphanumeric character. So "Led Tube", "Led_Tube" and "Ledtube"
# are all the same key. Add your trained class names here (any spelling).
LOAD_GROUP_LABEL_MAP = {
    "Incandascent_100w": LIGHT,
    "Incandescent_100w": LIGHT,
    "Led_50w": LIGHT,
    "Ledtube": LIGHT,
    "Pedestral_fan": FAN,
    "Pedestal_fan": FAN,
    "Ceilingfan": FAN,
}

# Fallback |delta P| rules, used ONLY when the label is not in the map
# (e.g. the classifier said Unknown).
LOAD_GROUP_CONFIG = {
    LIGHT: {"rules": [{"delta_p_min": 68.0, "delta_p_max": 76.0}]},
    FAN: {"rules": [{"delta_p_min": 54.0, "delta_p_max": 66.0}]},
}

DEFAULT_LOAD_GROUP_MATCH_MAX_DIST = 40.0
DEFAULT_LOAD_GROUP_POWER_TOLERANCE = 0.35
DEFAULT_MAX_OPEN_EVENT_AGE_SECONDS = 6 * 60 * 60


def _safe_float(value: Any, default: float = 0.0) -> float:
    try:
        value = float(value)
        return value if math.isfinite(value) else default
    except (TypeError, ValueError):
        return default


def _normalize_label(label: Optional[str]) -> str:
    """Lowercase and drop everything except letters/digits, so spacing,
    underscores, hyphens and case never break a label match."""
    if label is None:
        return ""
    return "".join(ch for ch in str(label).lower() if ch.isalnum())


def _label_to_group(label: Optional[str], label_map: Dict[str, str]):
    normalized = _normalize_label(label)
    if not normalized:
        return None
    for key, group in label_map.items():
        if _normalize_label(key) == normalized:
            return group
    return None


def classify_event(delta_p: float, signature: Optional[dict] = None,
                   label: Optional[str] = None,
                   config: dict = LOAD_GROUP_CONFIG,
                   label_map: dict = LOAD_GROUP_LABEL_MAP) -> str:
    """Classify by trusted ML label first, then measured |delta P| rules."""
    mapped = _label_to_group(label, label_map)
    if mapped is not None:
        return mapped

    abs_p = abs(_safe_float(delta_p))
    for group in (LIGHT, FAN):
        for rule in config.get(group, {}).get("rules", []):
            p_min = _safe_float(rule.get("delta_p_min"), float("-inf"))
            p_max = _safe_float(rule.get("delta_p_max"), float("inf"))
            if not (p_min <= abs_p <= p_max):
                continue
            sig_match = rule.get("signature_match")
            if sig_match is not None and (signature is None or not sig_match(signature)):
                continue
            return group
    return UNKNOWN


@dataclass
class _OpenEvent:
    group: str
    power_w: float
    signature: dict
    timestamp: datetime
    label: Optional[str] = None


class LoadGroupManager:
    """Aggregate whole-line CT ON/OFF events without forced OFF bookkeeping."""

    def __init__(self, distance_fn: Optional[Callable[[dict, dict], float]] = None,
                 classify_fn: Callable = classify_event,
                 config: dict = LOAD_GROUP_CONFIG,
                 match_max_dist: float = DEFAULT_LOAD_GROUP_MATCH_MAX_DIST,
                 power_match_tolerance: float = DEFAULT_LOAD_GROUP_POWER_TOLERANCE,
                 max_open_event_age_seconds: Optional[float] =
                     DEFAULT_MAX_OPEN_EVENT_AGE_SECONDS):
        self.distance_fn = distance_fn
        self.classify_fn = classify_fn
        self.config = config
        self.match_max_dist = max(0.0, _safe_float(match_max_dist))
        self.power_match_tolerance = max(0.0, _safe_float(power_match_tolerance))
        self.max_open_event_age_seconds = (
            None if max_open_event_age_seconds is None
            else max(0.0, _safe_float(max_open_event_age_seconds))
        )

        self.lighting_power_w = 0.0
        self.fan_power_w = 0.0
        self.unknown_power_w = 0.0
        self._open_events = []

        # Diagnostics for tuning the real installation.
        self.on_events = 0
        self.off_events = 0
        self.off_matched_events = 0
        self.off_rejected_events = 0
        self.classification_unknown_events = 0

    def classify(self, delta_p: float, signature: Optional[dict] = None,
                 label: Optional[str] = None) -> str:
        group = self.classify_fn(delta_p, signature, label, self.config)
        return group if group in (LIGHT, FAN, UNKNOWN) else UNKNOWN

    def _add(self, group: str, amount: float):
        amount = max(0.0, _safe_float(amount))
        if group == LIGHT:
            self.lighting_power_w += amount
        elif group == FAN:
            self.fan_power_w += amount
        else:
            self.unknown_power_w += amount

    def _subtract(self, group: str, amount: float):
        amount = max(0.0, _safe_float(amount))
        if group == LIGHT:
            self.lighting_power_w = max(0.0, self.lighting_power_w - amount)
        elif group == FAN:
            self.fan_power_w = max(0.0, self.fan_power_w - amount)
        else:
            self.unknown_power_w = max(0.0, self.unknown_power_w - amount)

    def handle_on_event(self, delta_p: float, signature: dict,
                        label: Optional[str] = None,
                        timestamp: Optional[datetime] = None) -> str:
        timestamp = timestamp or datetime.now()
        power = abs(_safe_float(delta_p))
        group = self.classify(delta_p, signature, label)
        self._add(group, power)
        self.on_events += 1
        if group == UNKNOWN:
            self.classification_unknown_events += 1
        print(f"[LOAD GROUP] ON  label={label!r} dP={power:.2f} W -> {group}")
        self._open_events.append(_OpenEvent(group, power, signature or {}, timestamp, label))
        return group

    def _find_best_open_event(self, power: float, signature: dict,
                              timestamp: datetime,
                              preferred_group: Optional[str] = None):
        """Return (index, distance, power_ratio_diff) only for valid matches."""
        if not self._open_events or self.distance_fn is None:
            return None, None, None

        best_idx = best_dist = best_power_diff = None
        for idx, ev in enumerate(self._open_events):
            if preferred_group is not None and ev.group != preferred_group:
                continue

            if self.max_open_event_age_seconds is not None:
                age = (timestamp - ev.timestamp).total_seconds()
                if age < 0 or age > self.max_open_event_age_seconds:
                    continue

            if ev.power_w > 1e-6:
                power_diff = abs(power - ev.power_w) / ev.power_w
                if power_diff > self.power_match_tolerance:
                    continue
            else:
                power_diff = 0.0 if power <= 1e-6 else float("inf")

            try:
                dist = _safe_float(self.distance_fn(signature or {}, ev.signature), float("inf"))
            except Exception:
                dist = float("inf")
            if dist > self.match_max_dist:
                continue

            if best_dist is None or dist < best_dist:
                best_idx, best_dist, best_power_diff = idx, dist, power_diff

        return best_idx, best_dist, best_power_diff

    def _label_to_group(self, label: Optional[str]) -> Optional[str]:
        return _label_to_group(label, LOAD_GROUP_LABEL_MAP)

    def handle_off_event(self, delta_p: float, signature: dict,
                         label: Optional[str] = None,
                         timestamp: Optional[datetime] = None):
        """
        Close only the ON event belonging to the resolved appliance group.

        The label is converted to LIGHT/FAN first, then matching is
        restricted to that group. This prevents a LIGHT OFF event from
        subtracting a FAN ON event merely because their signatures are close.
        """
        timestamp = timestamp or datetime.now()
        power = abs(_safe_float(delta_p))
        self.off_events += 1

        preferred_group = self._label_to_group(label)
        idx, _, _ = self._find_best_open_event(
            power, signature, timestamp, preferred_group=preferred_group
        )
        if idx is None:
            self.off_rejected_events += 1
            return UNKNOWN, 0.0

        ev = self._open_events.pop(idx)
        self._subtract(ev.group, ev.power_w)  # subtract original ON power
        self.off_matched_events += 1
        return ev.group, ev.power_w

    def prune_stale_open_events(self, now: Optional[datetime] = None):
        """Remove stale events from the matching pool without changing buckets."""
        if self.max_open_event_age_seconds is None:
            return 0
        now = now or datetime.now()
        cutoff = now - timedelta(seconds=self.max_open_event_age_seconds)
        before = len(self._open_events)
        self._open_events = [e for e in self._open_events if e.timestamp >= cutoff]
        return before - len(self._open_events)

    def reset(self):
        self.lighting_power_w = self.fan_power_w = self.unknown_power_w = 0.0
        self._open_events.clear()
        self.on_events = self.off_events = self.off_matched_events = 0
        self.off_rejected_events = self.classification_unknown_events = 0

    @property
    def total_power_w(self) -> float:
        return self.lighting_power_w + self.fan_power_w + self.unknown_power_w

    @property
    def open_event_count(self) -> int:
        return len(self._open_events)

    @property
    def off_match_rate(self) -> float:
        return (self.off_matched_events / self.off_events) if self.off_events else 1.0

    def snapshot(self) -> dict:
        return {
            "lighting_power_w": round(self.lighting_power_w, 2),
            "fan_power_w": round(self.fan_power_w, 2),
            "unknown_power_w": round(self.unknown_power_w, 2),
            "total_power_w": round(self.total_power_w, 2),
            "open_event_count": self.open_event_count,
            "on_events": self.on_events,
            "off_events": self.off_events,
            "off_matched_events": self.off_matched_events,
            "off_rejected_events": self.off_rejected_events,
            "off_match_rate": round(self.off_match_rate, 3),
            "unknown_classification_events": self.classification_unknown_events,
        }
"""
instance_manager.py

Appliance Instance Manager + State Tracking + Energy Tracking layer.

This module sits BETWEEN the existing XGBoost appliance detection
output and the dashboard/analytics layer. It does not touch event
detection, feature extraction, or the classifier in any way.

Pipeline position:

    XGBoost prediction (label, confidence, signature)
            |
            v
    InstanceManager.turn_on(...)   /   InstanceManager.resolve_and_turn_off(...)
    InstanceManager.turn_on_unknown(...) / InstanceManager.turn_off_unknown(...)
            |
            v
    ApplianceInstance objects (state, power, energy, runtime)
            |
            v
    ApplianceSession history (on completion)

Design notes:
- One InstanceManager per running process (mirrors the existing
  single-process `active_instances` global it replaces).
- Signature-distance based OFF matching is unchanged in spirit from the
  existing script's logic (signature_distance()); the caller passes
  that function in, so this module has zero dependency on the
  harmonic/signature format or on paho-mqtt/xgboost.
- Energy accumulation uses real wall-clock elapsed time between
  updates, not a fixed 1-second assumption, because the caller
  drives update_all() from live MQTT message arrival, which is not
  perfectly periodic.
- No HMM, no probabilistic smoothing. Deterministic on purpose, per
  the current design phase. If ON/OFF turns out noisy in practice,
  that's a reason to revisit this layer later -- not a reason to
  complicate it now.

INSTANCE LIFETIME MODEL (live-monitoring stage):
- Every ON event for a CLASSIFIED (trained) appliance creates a
  brand-new ApplianceInstance with a brand-new instance_id (via the
  itertools.count() sequence below). Runtime and energy are tracked
  PER SESSION (i.e. per ON->OFF run), not accumulated for the
  appliance's lifetime across multiple ON/OFF cycles. If Fan #2 turns
  off and back on, that is a new instance_id with runtime/energy
  starting fresh at 0 -- it is not "Fan #2 reactivated with its old
  totals". This matches the existing behavior of turn_on() (unchanged)
  and satisfies "Instance IDs must be maintained independently" / "do
  not simply use appliance_type as the unique key".
- UNKNOWN/unclassified appliances are a deliberate exception to the
  above: since there is no reliable signature to distinguish one
  never-before-seen appliance from another, every unknown ON/OFF event
  is lumped into a SINGLE shared "Unknown Load" instance
  (turn_on_unknown / turn_off_unknown below) rather than spawning a new
  unmatched instance per event. This keeps the dashboard from filling
  up with unmatched rows every time an untrained appliance is used --
  it shows one aggregate "Unknown Load" wattage instead.
- To keep OFF appliances visible on the dashboard (frozen runtime +
  energy, per spec section 8/18) instead of disappearing the instant
  they turn off, closed instances are retained in `instances_by_id`
  for a bounded window (MAX_RETAINED_OFF_INSTANCES) rather than being
  deleted immediately. Older OFF instances are trimmed to bound memory
  growth. This retention is purely a dashboard convenience; permanent
  history still also lives in `self.history` (ApplianceSession),
  unbounded, for any future reporting needs.

OFF-EVENT RESOLUTION -- CORRECTNESS FIX (see module-level constants
below and resolve_and_turn_off()):
- Event DETECTION (an electrical change happened, and whether it's a
  positive or negative change) is entirely the EventDetector's job and
  is untouched here. This module only does step 4/5 of the pipeline:
  identify WHICH appliance, then update instance state.
- Previously, resolve_and_turn_off() accepted a `match_max_dist`
  constructor argument but never actually enforced it: it always
  returned the globally closest active instance, however poor the
  match, which silently forced OFF events onto whatever happened to be
  active (see the ceilingfan/ledtube mix-up this fix addresses). Both
  the distance threshold AND an additional relative power-consistency
  check are now REQUIRED for a match; otherwise the method returns
  (None, None, None) so the caller can fall back to independent
  classification or "Unknown" instead of guessing. See the class
  docstring below and the caller in main.py's on_event_ready() for the
  full fallback chain.
- OFF events NEVER require a prior ON event from this process (an
  appliance can already be running when the app starts) and NEVER
  create a new instance -- both were already true of this module and
  remain true; this fix only tightens *which* existing instance (if
  any) is allowed to be matched.
"""

import itertools
from dataclasses import dataclass, asdict
from datetime import datetime
from typing import Callable, Optional


def _now():
    return datetime.now()


def _fmt_dt(dt: Optional[datetime]) -> Optional[str]:
    return dt.strftime("%Y-%m-%d %H:%M:%S") if dt else None


def _fmt_hms(total_seconds: float) -> str:
    """Format a runtime duration as HH:MM:SS for the dashboard."""
    total_seconds = max(0, int(round(total_seconds)))
    hours, rem = divmod(total_seconds, 3600)
    minutes, seconds = divmod(rem, 60)
    return f"{hours:02d}:{minutes:02d}:{seconds:02d}"


# How many recently-turned-OFF instances to keep visible on the dashboard
# (per process lifetime, in memory only). Bounds memory growth; does not
# affect the permanent ApplianceSession history.
MAX_RETAINED_OFF_INSTANCES = 50

# Label used for the single, lumped bucket that absorbs every
# unclassified/novel appliance ON+OFF event. Kept as one shared
# instance rather than one-per-event -- see turn_on_unknown/
# turn_off_unknown below.
UNKNOWN_LABEL = "Unknown Load"

# ======================================================
# Tunable constants -- OFF-event active-instance matching
# ======================================================
# Extra relative power-consistency gate applied ON TOP OF match_max_dist
# in resolve_and_turn_off(): the OFF event's power magnitude must be
# within this fraction of the candidate active instance's own currently
# tracked power draw to even be considered, regardless of how close the
# harmonic signature distance looks. This is what stops e.g. a ~71W
# light OFF from being absorbed by a ~59W fan instance just because it's
# the only thing active. Tune against the power_diff% figures the debug
# log below prints for your real appliances -- a value that's too tight
# will reject genuine matches (real appliances vary run-to-run), too
# loose and it stops protecting anything.
DEFAULT_POWER_MATCH_TOLERANCE = 0.35


@dataclass
class ApplianceSession:
    """A single completed ON->OFF run of one physical appliance instance."""
    instance_id: int
    appliance_type: str
    start_time: datetime
    end_time: datetime
    runtime_seconds: float
    energy_wh: float

    @property
    def energy_kwh(self) -> float:
        return self.energy_wh / 1000.0

    def to_dict(self):
        d = asdict(self)
        d["start_time"] = self.start_time.isoformat()
        d["end_time"] = self.end_time.isoformat()
        d["energy_kwh"] = self.energy_kwh
        return d


@dataclass
class ApplianceInstance:
    """A single physical appliance instance (one ON->OFF session)."""
    instance_id: int
    appliance_type: str
    signature: dict
    confidence: float
    current_power_w: float
    start_time: datetime
    last_update_time: datetime
    state: str = "ON"
    energy_wh: float = 0.0
    runtime_seconds: float = 0.0
    turned_off_at: Optional[datetime] = None

    @property
    def energy_kwh(self) -> float:
        return self.energy_wh / 1000.0

    def accumulate(self, timestamp: datetime) -> float:
        """
        Advance this instance's energy/runtime up to `timestamp`, using
        its currently tracked power. Never runs the classifier -- this
        is the "continuous power tracking" mechanism: we trust the
        power estimate captured at ON time until an actual OFF event
        (or a future re-estimation step) changes it.

        Returns the energy (in Wh) added by this call, so callers can
        maintain a running cumulative total (e.g. for a daily-energy
        counter) without re-summing every instance on every tick.
        """
        if timestamp <= self.last_update_time:
            return 0.0
        elapsed_seconds = (timestamp - self.last_update_time).total_seconds()
        delta_wh = self.current_power_w * elapsed_seconds / 3600.0
        self.energy_wh += delta_wh
        self.runtime_seconds += elapsed_seconds
        self.last_update_time = timestamp
        return delta_wh

    def to_dict(self):
        """
        Matches the dashboard/live-monitoring data model:
        instance_id, appliance_type, state, current_power_w, confidence,
        turned_on_at, turned_off_at, runtime_seconds, runtime (HH:MM:SS),
        energy_kwh, signature.

        current_power_w reports 0.0 once OFF (there is no "current" draw
        for a stopped appliance) -- its last known power is still
        available internally via `current_power_w` on the object itself
        if ever needed, this to_dict() just reflects dashboard semantics.
        """
        is_on = self.state == "ON"
        return {
            "instance_id": self.instance_id,
            "appliance_type": self.appliance_type,
            "state": self.state,
            "current_power_w": round(self.current_power_w, 2) if is_on else 0.0,
            "confidence": round(self.confidence, 2),
            "turned_on_at": _fmt_dt(self.start_time),
            "turned_off_at": _fmt_dt(self.turned_off_at),
            "runtime_seconds": round(self.runtime_seconds, 1),
            "runtime": _fmt_hms(self.runtime_seconds),
            "energy_kwh": round(self.energy_kwh, 6),
            "signature": self.signature,
        }


DEFAULT_MAX_INSTANCES = 10  # fallback for appliance types with no configured limit


class InstanceManager:
    """
    Owns all currently-ON appliance instances and their closed-session
    history. Replaces the old `active_instances` defaultdict one-for-one,
    plus adds timestamps, energy, runtime, sessions, and instance limits.

    OFF-event resolution policy (resolve_and_turn_off):
        1. Compare the OFF event's signature/power against every
           currently ACTIVE classified instance (across all types).
        2. A candidate is only eligible if its relative power difference
           is within `power_match_tolerance` of the OFF event's power.
        3. Among eligible candidates, the one with the smallest
           signature distance wins -- but ONLY if that distance is also
           <= `match_max_dist`.
        4. If no candidate survives both gates, return (None, None,
           None). The caller (main.py's on_event_ready) is expected to
           then fall back to trusting the classifier's own prediction
           (if confident) or to "Unknown" -- this module deliberately
           does not guess.
        This directly implements spec sections 3/13/15: event detection
        is decoupled from appliance identification, OFF never forces a
        weak match, and "Unknown" is an accepted, correct outcome.
    """

    def __init__(self, instance_limits: Optional[dict] = None,
                 distance_fn: Optional[Callable[[dict, dict], float]] = None,
                 match_max_dist: float = 40.0,
                 power_match_tolerance: float = DEFAULT_POWER_MATCH_TOLERANCE):
        self._id_counter = itertools.count(1)
        self.active = {}    # appliance_type -> list[ApplianceInstance]
        self.history = {}   # appliance_type -> list[ApplianceSession]  (unbounded, permanent)
        self.instance_limits = instance_limits or {}
        self.distance_fn = distance_fn
        self.match_max_dist = match_max_dist
        self.power_match_tolerance = power_match_tolerance

        # Flat instance_id -> ApplianceInstance view covering every ON
        # instance plus a bounded window of recently-closed OFF instances.
        # This is what the dashboard reads so OFF appliances don't vanish
        # the instant they turn off (see MAX_RETAINED_OFF_INSTANCES).
        self.instances_by_id = {}

        # Running total of ALL energy ever accumulated by any instance,
        # across the whole process lifetime. Never decreases. This is the
        # basis for the "today's energy" dashboard counter: the caller
        # subtracts a value captured at local midnight from this running
        # total. Kept here (rather than re-summed from instances_by_id on
        # every poll) because trimmed/closed instances must not stop
        # contributing to the day's total once they age out of the
        # retained window.
        self.cumulative_energy_wh = 0.0

    # ---------------- limits ----------------

    def _limit_for(self, appliance_type: str) -> int:
        return self.instance_limits.get(appliance_type, DEFAULT_MAX_INSTANCES)

    def active_count(self, appliance_type: str) -> int:
        return len(self.active.get(appliance_type, []))

    # ---------------- ON (classified appliances) ----------------

    def turn_on(self, appliance_type: str, power_w: float, confidence: float,
                signature: dict, timestamp: Optional[datetime] = None):
        """
        Create a new active instance for `appliance_type`.

        Returns the new ApplianceInstance, or None if the configured
        max-instance limit for this type is already reached (the
        caller decides what, if anything, to log/do about that --
        this just refuses to create a phantom instance past the limit).

        NOTE: this is for CLASSIFIED (trained) appliance types only.
        For unclassified/novel loads, use turn_on_unknown() instead so
        they get lumped into one shared bucket rather than spawning a
        new unmatched instance per event.

        This is the ONLY place a new classified instance is ever
        created. resolve_and_turn_off() never creates one -- an OFF
        event can only close an instance that already exists, or
        result in no match at all (section 13/18: "Do not create a NEW
        active appliance instance for an OFF event").
        """
        timestamp = timestamp or _now()

        limit = self._limit_for(appliance_type)
        bucket = self.active.setdefault(appliance_type, [])
        if len(bucket) >= limit:
            return None

        instance = ApplianceInstance(
            instance_id=next(self._id_counter),
            appliance_type=appliance_type,
            signature=signature,
            confidence=confidence,
            current_power_w=power_w,
            start_time=timestamp,
            last_update_time=timestamp,
            state="ON",
        )
        bucket.append(instance)
        self.instances_by_id[instance.instance_id] = instance
        self._trim_closed_instances()
        return instance

    # ---------------- ON/OFF (unclassified / novel appliances) ----------------

    def turn_on_unknown(self, power_w: float, confidence: float, signature: dict,
                         timestamp: Optional[datetime] = None):
        """
        ON event handling for unclassified ("Unknown") appliances.

        Unlike turn_on(), this does NOT create a new instance per event.
        Every unknown load is lumped into a single persistent
        "Unknown Load" instance so an unfamiliar appliance turning on
        doesn't spam the dashboard with a new unmatched row each time --
        it just adds its wattage to one running bucket.

        If an Unknown Load instance is already active, its power is
        increased by `power_w` -- but its energy is first accumulated up
        to `timestamp` at the OLD power level, so energy already accrued
        isn't retroactively recomputed at the new, higher wattage.
        Otherwise a fresh Unknown Load instance is created (mirrors
        turn_on(), just under the fixed UNKNOWN_LABEL).
        """
        timestamp = timestamp or _now()
        bucket = self.active.setdefault(UNKNOWN_LABEL, [])

        if bucket:
            instance = bucket[0]
            self.cumulative_energy_wh += instance.accumulate(timestamp)
            instance.current_power_w += power_w
            instance.confidence = confidence
            instance.signature = signature
            return instance

        instance = ApplianceInstance(
            instance_id=next(self._id_counter),
            appliance_type=UNKNOWN_LABEL,
            signature=signature,
            confidence=confidence,
            current_power_w=power_w,
            start_time=timestamp,
            last_update_time=timestamp,
            state="ON",
        )
        bucket.append(instance)
        self.instances_by_id[instance.instance_id] = instance
        self._trim_closed_instances()
        return instance

    def turn_off_unknown(self, power_w: float, timestamp: Optional[datetime] = None):
        """
        OFF event handling for unclassified ("Unknown") appliances.

        There is no reliable signature to tell WHICH unknown appliance
        turned off (that's the whole point of it being unknown), so
        instead of signature-matching, this simply reduces the shared
        Unknown Load instance's wattage by `power_w`:

        - If remaining power is still > ~0, the bucket stays ON at the
          reduced wattage (some other unknown load is still running).
        - If remaining power drops to ~0, the bucket is closed like a
          normal instance (session recorded, moved to OFF/frozen) so it
          doesn't sit at 0W forever and a future unknown ON starts clean.

        Also used by main.py as the bookkeeping call for a genuinely
        "Unknown OFF" resolution (section 4/15: an OFF event for a
        pre-existing appliance this process never saw turn ON, and that
        the classifier itself isn't confident enough about either). In
        that case there may be no existing Unknown Load bucket to
        reduce -- that's fine, see the None return below; the caller
        does not need one to exist to report "Unknown".

        Returns the (still- or now-closed) instance, or None if there
        was no active Unknown Load instance to reduce -- e.g. an
        unknown OFF event arriving with nothing currently attributed as
        unknown power. Treat that as a no-op, same as
        resolve_and_turn_off() returning (None, None, None).
        """
        timestamp = timestamp or _now()
        bucket = self.active.get(UNKNOWN_LABEL, [])
        if not bucket:
            return None

        instance = bucket[0]
        self.cumulative_energy_wh += instance.accumulate(timestamp)
        instance.current_power_w = max(0.0, instance.current_power_w - power_w)

        if instance.current_power_w <= 1e-6:
            bucket.pop(0)
            instance.state = "OFF"
            instance.turned_off_at = timestamp

            session = ApplianceSession(
                instance_id=instance.instance_id,
                appliance_type=instance.appliance_type,
                start_time=instance.start_time,
                end_time=timestamp,
                runtime_seconds=instance.runtime_seconds,
                energy_wh=instance.energy_wh,
            )
            self.history.setdefault(UNKNOWN_LABEL, []).append(session)
            self._trim_closed_instances()

        return instance

    # ---------------- continuous tracking ----------------

    def update_all(self, timestamp: Optional[datetime] = None):
        """
        Advance energy/runtime for every active instance up to `timestamp`.

        Call this on every incoming meter sample (cheap -- no ML, no
        signature work), not just at detected event boundaries. This
        is what gives continuous energy accumulation between events,
        using real elapsed time rather than assuming exactly 1 second.
        Applies equally to the Unknown Load bucket -- it's just another
        entry in `self.active`.
        """
        timestamp = timestamp or _now()
        for bucket in self.active.values():
            for inst in bucket:
                self.cumulative_energy_wh += inst.accumulate(timestamp)

    # ---------------- OFF (classified appliances) ----------------

    def resolve_and_turn_off(self, signature: dict, fallback_label: str,
                              timestamp: Optional[datetime] = None,
                              exclude_labels: Optional[set] = None,
                              power_w: Optional[float] = None,
                              restrict_to_label: bool = False,
                              candidate_labels: Optional[set] = None,
                              power_tolerance_override: Optional[float] = None,
                              match_dist_override: Optional[float] = None):
        """
        Find the active instance whose stored ON signature is closest to
        `signature` AND whose own tracked power is consistent with
        `power_w`, close its session, and remove it from `active`.

        When `restrict_to_label=True`, only instances whose appliance type
        equals `fallback_label` are eligible. This is the normal first-pass
        OFF resolution when the classifier is trusted. `candidate_labels`
        can be used for an explicit recovery set. Optional tolerance/distance
        overrides allow a stricter second-pass recovery without changing the
        normal matching thresholds used elsewhere.

        EVENT DETECTION vs APPLIANCE IDENTIFICATION (section 3): this
        method assumes the caller has ALREADY decided a real OFF event
        occurred (that's the EventDetector's job, independent of
        whether any appliance was ever seen turning ON). This method
        only answers "which known active instance, if any, does this
        correspond to" -- it is never involved in deciding whether an
        event happened at all.

        `exclude_labels` defaults to excluding UNKNOWN_LABEL: the
        Unknown Load bucket's stored "signature" is an aggregate of
        whatever unrelated novel appliances happened to be running, not
        a real single-appliance signature, so it must never be eligible
        to "win" a distance match against a genuine classified OFF
        event. Unknown OFF events should go through turn_off_unknown()
        instead of this method entirely. Pass exclude_labels=set() if
        you ever need to override this.

        MATCH GATES (both required, see class docstring):
          1. distance <= self.match_max_dist
          2. relative power difference <= self.power_match_tolerance
             (only enforced when `power_w` is supplied and the
             candidate's tracked power is non-zero; omit power_w to
             fall back to distance-only gating for callers that don't
             have a power reading handy).
        If no active instance survives both gates, returns
        (None, None, None) -- the caller should NOT create a new
        instance or force a low-confidence guess; it should fall back
        to independent classification (if the classifier itself is
        confident) or report "Unknown" (section 3/4/15/18).

        Returns (resolved_label, closed_instance, distance).
        """
        timestamp = timestamp or _now()
        exclude_labels = {UNKNOWN_LABEL} if exclude_labels is None else exclude_labels

        if self.distance_fn is None:
            raise RuntimeError("InstanceManager requires a distance_fn to resolve OFF events")

        power_tolerance = (
            self.power_match_tolerance
            if power_tolerance_override is None
            else max(0.0, float(power_tolerance_override))
        )
        match_distance_limit = (
            self.match_max_dist
            if match_dist_override is None
            else max(0.0, float(match_dist_override))
        )

        # Debug trail for every candidate considered (spec section 9):
        # label, index, signature distance, the candidate's own tracked
        # power, the relative power difference, and whether it passed
        # the power gate. Printed unconditionally so a wrong resolution
        # (or a correct rejection) is always inspectable from the logs.
        candidates = []
        best_label, best_idx, best_dist = None, None, None

        for label, bucket in self.active.items():
            if label in exclude_labels:
                continue
            if restrict_to_label and fallback_label and label != fallback_label:
                continue
            if candidate_labels is not None and label not in candidate_labels:
                continue
            for idx, inst in enumerate(bucket):
                dist = self.distance_fn(signature, inst.signature)

                power_ratio_diff = None
                within_power_tolerance = True
                if power_w is not None and inst.current_power_w > 1e-6:
                    power_ratio_diff = abs(power_w - inst.current_power_w) / inst.current_power_w
                    within_power_tolerance = power_ratio_diff <= power_tolerance

                candidates.append((label, idx, dist, inst.current_power_w,
                                    power_ratio_diff, within_power_tolerance))

                if not within_power_tolerance:
                    # Power magnitude alone rules this instance out --
                    # don't let a coincidentally-close harmonic distance
                    # override an implausible power jump.
                    continue

                if best_dist is None or dist < best_dist:
                    best_label, best_idx, best_dist = label, idx, dist

        print("[OFF RESOLUTION] active-instance candidates:")
        if not candidates:
            print("    (no active classified instances)")
        for label, idx, dist, inst_power, ratio, in_tol in candidates:
            ratio_str = f"{ratio * 100:.1f}%" if ratio is not None else "n/a"
            print(f"    {label}#{idx}: power={inst_power:.2f}W dist={dist:.2f} "
                  f"power_diff={ratio_str} within_power_tolerance={in_tol}")

        if best_label is None:
            print("    -> REJECTED: no active instance within power tolerance "
                  f"({power_tolerance * 100:.0f}%)")
            return None, None, None

        if best_dist > match_distance_limit:
            print(f"    -> REJECTED: best candidate '{best_label}#{best_idx}' "
                  f"dist={best_dist:.2f} exceeds match_max_dist={match_distance_limit}")
            return None, None, None

        print(f"    -> SELECTED: '{best_label}#{best_idx}' dist={best_dist:.2f}")

        bucket = self.active[best_label]
        instance = bucket.pop(best_idx)
        self.cumulative_energy_wh += instance.accumulate(timestamp)  # final energy/runtime top-up
        instance.state = "OFF"
        instance.turned_off_at = timestamp
        # instance stays in instances_by_id (same object) so the
        # dashboard keeps showing it, frozen, until it's trimmed.

        session = ApplianceSession(
            instance_id=instance.instance_id,
            appliance_type=instance.appliance_type,
            start_time=instance.start_time,
            end_time=timestamp,
            runtime_seconds=instance.runtime_seconds,
            energy_wh=instance.energy_wh,
        )
        self.history.setdefault(best_label, []).append(session)

        self._trim_closed_instances()

        return best_label, instance, best_dist

    def _trim_closed_instances(self):
        """Keep instances_by_id from growing unbounded: retain every ON
        instance plus only the most-recently-closed OFF instances."""
        closed_ids = [iid for iid, inst in self.instances_by_id.items() if inst.state == "OFF"]
        excess = len(closed_ids) - MAX_RETAINED_OFF_INSTANCES
        if excess <= 0:
            return
        closed_ids.sort(key=lambda iid: self.instances_by_id[iid].turned_off_at or datetime.min)
        for iid in closed_ids[:excess]:
            del self.instances_by_id[iid]

    # ---------------- aggregates ----------------

    @property
    def total_active_power_w(self) -> float:
        """Sum of current_power_w across all ON instances (all types,
        including the Unknown Load bucket)."""
        return sum(inst.current_power_w for bucket in self.active.values() for inst in bucket)

    @property
    def active_instance_count(self) -> int:
        """Count of all ON instances (all types, including Unknown Load)."""
        return sum(len(bucket) for bucket in self.active.values())

    # ---------------- read-only snapshots ----------------

    def live_snapshot(self) -> dict:
        """
        Per-appliance-type aggregate (same shape as the old UI["appliances"]
        entries: on/power_w/confidence), plus a per-instance breakdown
        under "instances" -- ON instances of this type only.
        """
        snapshot = {}
        for label, bucket in self.active.items():
            snapshot[label] = {
                "on": len(bucket) > 0,
                "power_w": sum(i.current_power_w for i in bucket),
                "confidence": bucket[-1].confidence if bucket else 0.0,
                "instances": [i.to_dict() for i in bucket],
            }
        return snapshot

    def all_instances_snapshot(self) -> list:
        """
        Flat, instance_id-ordered view of every ON instance plus the
        recently-closed OFF instances still being retained. This is what
        the dashboard's "Active Circuits" panel renders -- unlike
        `active`, it does not lose an instance the moment it turns OFF,
        so runtime/energy stay visible (frozen) after shutoff. The
        Unknown Load bucket shows up here like any other instance.
        """
        return [
            inst.to_dict()
            for inst in sorted(
                self.instances_by_id.values(),
                key=lambda i: i.instance_id,
                reverse=True,
            )
        ]

    def history_snapshot(self) -> dict:
        return {
            label: [s.to_dict() for s in sessions]
            for label, sessions in self.history.items()
        }

    def all_labels(self) -> set:
        return set(self.active) | set(self.history)
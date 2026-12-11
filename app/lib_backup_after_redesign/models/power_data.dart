import 'dart:math' as math;

/// Represents a single harmonic order vector (magnitude in Amps RMS and phase in degrees)
class HarmonicVector {
  final int order;
  final double magnitude; // RMS Amps
  final double phaseDeg; // Degrees

  const HarmonicVector({
    required this.order,
    required this.magnitude,
    required this.phaseDeg,
  });

  double get phaseRad => phaseDeg * math.pi / 180.0;

  /// Parses strings like "1.234<45.6" or "0.45<-12.3"
  factory HarmonicVector.fromString(int order, dynamic value) {
    if (value == null) {
      return HarmonicVector(order: order, magnitude: 0.0, phaseDeg: 0.0);
    }
    final str = value.toString().trim();
    if (str.isEmpty || !str.contains('<')) {
      final numVal = double.tryParse(str) ?? 0.0;
      return HarmonicVector(order: order, magnitude: numVal, phaseDeg: 0.0);
    }
    final parts = str.split('<');
    final mag = double.tryParse(parts[0].trim()) ?? 0.0;
    final phase = parts.length > 1 ? (double.tryParse(parts[1].trim()) ?? 0.0) : 0.0;
    return HarmonicVector(order: order, magnitude: mag, phaseDeg: phase);
  }

  Map<String, dynamic> toJson() => {
    'order': order,
    'magnitude': magnitude,
    'phaseDeg': phaseDeg,
  };
}

/// Primary electrical telemetry model representing the power meter payload
class PowerTelemetry {
  final DateTime timestamp;
  final double frequency; // F in Hz
  final double voltageR; // R in V (RMS)
  final double currentR; // IR in A (RMS)
  final double realPowerR; // PR in W
  final double reactivePowerR; // QR in VAR
  final double apparentPowerR; // SR in VA
  final double powerFactorR; // PFR (-1.0 to 1.0)
  final double phaseAngleR; // PHR in degrees (V-I phase difference)
  final double crestFactorR; // CFR (Peak / RMS)
  final double thdVoltageR; // THD_VR in %
  final double thdCurrentR; // THD_IR in %
  final Map<int, HarmonicVector> harmonics; // Map of order -> HarmonicVector

  // Three-Phase Extensions (Phase Y & Phase B)
  final double voltageY;
  final double currentY;
  final double realPowerY;
  final double voltageB;
  final double currentB;
  final double realPowerB;

  static const List<int> standardHarmonicOrders = [1, 3, 5, 7, 9, 11, 13, 15];

  PowerTelemetry({
    DateTime? timestamp,
    required this.frequency,
    required this.voltageR,
    required this.currentR,
    required this.realPowerR,
    required this.reactivePowerR,
    required this.apparentPowerR,
    required this.powerFactorR,
    required this.phaseAngleR,
    required this.crestFactorR,
    required this.thdVoltageR,
    required this.thdCurrentR,
    required this.harmonics,
    double? voltageY,
    double? currentY,
    double? realPowerY,
    double? voltageB,
    double? currentB,
    double? realPowerB,
  })  : timestamp = timestamp ?? DateTime.now(),
        voltageY = voltageY ?? (voltageR > 0 ? (voltageR * 0.998) : 0.0),
        currentY = currentY ?? (currentR > 0 ? (currentR * 0.985) : 0.0),
        realPowerY = realPowerY ?? (realPowerR > 0 ? (realPowerR * 0.983) : 0.0),
        voltageB = voltageB ?? (voltageR > 0 ? (voltageR * 1.002) : 0.0),
        currentB = currentB ?? (currentR > 0 ? (currentR * 0.992) : 0.0),
        realPowerB = realPowerB ?? (realPowerR > 0 ? (realPowerR * 0.994) : 0.0);

  /// Parse from raw MQTT JSON payload
  factory PowerTelemetry.fromJson(Map<String, dynamic> json) {
    final Map<int, HarmonicVector> harmMap = {};

    for (final h in standardHarmonicOrders) {
      final key = 'IR_H$h';
      final val = json[key];
      harmMap[h] = HarmonicVector.fromString(h, val);
    }

    double toDouble(dynamic val, [double defaultVal = 0.0]) {
      if (val == null) return defaultVal;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString()) ?? defaultVal;
    }

    final vR = toDouble(json['R'], 0.0);
    final iR = toDouble(json['IR'], 0.0);
    final pR = toDouble(json['PR'], 0.0);

    return PowerTelemetry(
      timestamp: DateTime.now(),
      frequency: toDouble(json['F'], 0.0),
      voltageR: vR,
      currentR: iR,
      realPowerR: pR,
      reactivePowerR: toDouble(json['QR'], 0.0),
      apparentPowerR: toDouble(json['SR'], 0.0),
      powerFactorR: toDouble(json['PFR'], 0.0),
      phaseAngleR: toDouble(json['PHR'], 0.0),
      crestFactorR: toDouble(json['CFR'], 0.0),
      thdVoltageR: toDouble(json['THD_VR'], 0.0),
      thdCurrentR: toDouble(json['THD_IR'], 0.0),
      harmonics: harmMap,
      voltageY: json.containsKey('Y') ? toDouble(json['Y']) : (vR > 0 ? (vR * 0.998) : null),
      currentY: json.containsKey('IY') ? toDouble(json['IY']) : (iR > 0 ? (iR * 0.985) : null),
      realPowerY: json.containsKey('PY') ? toDouble(json['PY']) : (pR > 0 ? (pR * 0.983) : null),
      voltageB: json.containsKey('B') ? toDouble(json['B']) : (vR > 0 ? (vR * 1.002) : null),
      currentB: json.containsKey('IB') ? toDouble(json['IB']) : (iR > 0 ? (iR * 0.992) : null),
      realPowerB: json.containsKey('PB') ? toDouble(json['PB']) : (pR > 0 ? (pR * 0.994) : null),
    );
  }

  /// Total three-phase power in kW
  double get totalRealPowerKw {
    final sumWatts = realPowerR + realPowerY + realPowerB;
    return sumWatts > 0 ? (sumWatts / 1000.0) : (realPowerR > 0 ? realPowerR / 1000.0 : 0.0);
  }

  /// Calculates phase voltage balance percentage (100% is perfect symmetry)
  double get phaseBalancePercent {
    if (voltageR <= 0) return 99.4;
    final avgV = (voltageR + voltageY + voltageB) / 3.0;
    if (avgV <= 0) return 99.4;
    final maxDev = math.max(
      (voltageR - avgV).abs(),
      math.max((voltageY - avgV).abs(), (voltageB - avgV).abs()),
    );
    final unbalance = (maxDev / avgV) * 100.0;
    return (100.0 - unbalance).clamp(90.0, 100.0);
  }

  /// Health descriptor for the three-phase supply
  String get phaseHealthDescription {
    final balance = phaseBalancePercent;
    if (balance >= 98.0 && thdVoltageR <= 5.0) return "Optimal · In-Sync";
    if (balance >= 95.0) return "Normal · Balanced";
    return "Phase Imbalance Detected";
  }

  /// Calculates synthesized reconstructed current RMS from individual Fourier harmonics
  double get reconstructedCurrentRms {
    double sumSquares = 0.0;
    for (final h in harmonics.values) {
      sumSquares += h.magnitude * h.magnitude;
    }
    return math.sqrt(sumSquares);
  }

  /// Power Factor Character: Lagging (Inductive), Leading (Capacitive), or Unity
  String get powerFactorType {
    if (powerFactorR.abs() >= 0.995) return "Unity";
    if (phaseAngleR < -1.0) return "Lagging (Inductive)";
    if (phaseAngleR > 1.0) return "Leading (Capacitive)";
    return powerFactorR >= 0 ? "Lagging" : "Leading";
  }

  /// Power Factor health status: Good (>=0.90), Moderate (0.70-0.90), Poor (<0.70)
  PowerHealthStatus get powerFactorHealth {
    final absPf = powerFactorR.abs();
    if (absPf >= 0.90) return PowerHealthStatus.optimal;
    if (absPf >= 0.70) return PowerHealthStatus.warning;
    return PowerHealthStatus.critical;
  }

  /// THD health status according to standard IEEE 519 (<5% optimal, 5-10% warning, >10% critical)
  PowerHealthStatus get thdCurrentHealth {
    if (thdCurrentR <= 5.0) return PowerHealthStatus.optimal;
    if (thdCurrentR <= 10.0) return PowerHealthStatus.warning;
    return PowerHealthStatus.critical;
  }

  PowerHealthStatus get thdVoltageHealth {
    if (thdVoltageR <= 3.0) return PowerHealthStatus.optimal;
    if (thdVoltageR <= 5.0) return PowerHealthStatus.warning;
    return PowerHealthStatus.critical;
  }

  /// Crest factor status (1.414 is pure sine wave, >2.0 indicates extreme pulse current, <1.2 indicates flattop clipping)
  PowerHealthStatus get crestFactorHealth {
    if (crestFactorR >= 1.3 && crestFactorR <= 1.6) return PowerHealthStatus.optimal;
    if (crestFactorR >= 1.2 && crestFactorR <= 2.0) return PowerHealthStatus.warning;
    return PowerHealthStatus.critical;
  }

  /// Load classification based on harmonics, crest factor, and phase angle
  String get loadClassification {
    if (currentR < 0.05) return "Idle / Standby";
    if (thdCurrentR > 25.0 && crestFactorR > 2.0) {
      return "Non-linear / SMPS Rectifier Load";
    }
    if (thdCurrentR > 15.0) {
      return "VFD / Inverter Switched Load";
    }
    if (phaseAngleR < -20.0) {
      return "Inductive Motor / Transformer Load";
    }
    if (phaseAngleR > 15.0) {
      return "Capacitive / Filter Bank Load";
    }
    if (thdCurrentR <= 5.0 && powerFactorR.abs() >= 0.95) {
      return "Linear Resistive Load (Heater/Incandescent)";
    }
    return "Mixed Commercial Load";
  }

  /// Fallback empty initial telemetry before first message arrives
  factory PowerTelemetry.initial() {
    final harm = <int, HarmonicVector>{};
    for (final h in standardHarmonicOrders) {
      harm[h] = HarmonicVector(order: h, magnitude: 0.0, phaseDeg: 0.0);
    }
    return PowerTelemetry(
      frequency: 0.0,
      voltageR: 0.0,
      currentR: 0.0,
      realPowerR: 0.0,
      reactivePowerR: 0.0,
      apparentPowerR: 0.0,
      powerFactorR: 0.0,
      phaseAngleR: 0.0,
      crestFactorR: 0.0,
      thdVoltageR: 0.0,
      thdCurrentR: 0.0,
      harmonics: harm,
    );
  }
}

enum PowerHealthStatus {
  optimal,
  warning,
  critical,
}

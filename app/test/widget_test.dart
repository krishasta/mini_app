import 'package:flutter_test/flutter_test.dart';
import 'package:mqtt_power_analyzer/models/power_data.dart';

void main() {
  test('PowerTelemetry JSON parsing and harmonic vector reconstruction', () {
    final sampleJson = {
      "F": 50.02,
      "R": 232.4,
      "IR": 5.120,
      "PR": 1150.2,
      "QR": 310.5,
      "SR": 1191.0,
      "PFR": 0.965,
      "PHR": -15.2,
      "CFR": 1.442,
      "THD_VR": 1.82,
      "THD_IR": 4.15,
      "IR_H1": "5.100<0.0",
      "IR_H3": "0.120<45.0",
      "IR_H5": "0.080<-30.0",
      "IR_H7": "0.040<15.0",
      "IR_H9": "0.020<0.0",
      "IR_H11": "0.010<0.0",
      "IR_H13": "0.005<0.0",
      "IR_H15": "0.002<0.0",
    };

    final telemetry = PowerTelemetry.fromJson(sampleJson);

    expect(telemetry.frequency, equals(50.02));
    expect(telemetry.voltageR, equals(232.4));
    expect(telemetry.currentR, equals(5.120));
    expect(telemetry.realPowerR, equals(1150.2));
    expect(telemetry.powerFactorR, equals(0.965));
    expect(telemetry.phaseAngleR, equals(-15.2));
    expect(telemetry.powerFactorType, contains("Lagging"));
    expect(telemetry.powerFactorHealth, equals(PowerHealthStatus.optimal));
    expect(telemetry.thdCurrentHealth, equals(PowerHealthStatus.optimal));

    // Verify harmonic order 3
    final h3 = telemetry.harmonics[3];
    expect(h3, isNotNull);
    expect(h3!.magnitude, equals(0.120));
    expect(h3.phaseDeg, equals(45.0));

    // Verify reconstructed current
    expect(telemetry.reconstructedCurrentRms, greaterThan(5.0));
  });

  test('HarmonicVector parses formatted string', () {
    final v1 = HarmonicVector.fromString(1, "4.250<12.5");
    expect(v1.magnitude, equals(4.250));
    expect(v1.phaseDeg, equals(12.5));

    final v2 = HarmonicVector.fromString(3, "0.450");
    expect(v2.magnitude, equals(0.450));
    expect(v2.phaseDeg, equals(0.0));

    final vNull = HarmonicVector.fromString(5, null);
    expect(vNull.magnitude, equals(0.0));
    expect(vNull.phaseDeg, equals(0.0));
  });
}

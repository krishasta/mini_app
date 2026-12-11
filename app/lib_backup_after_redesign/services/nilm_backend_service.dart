import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Represents an AI-classified appliance from the NILM backend
class NilmApplianceState {
  final String name;
  final bool isOn;
  final double activePowerW;
  final int runtimeSeconds;
  final double energyKWh;
  final double confidence;
  final int healthScore; // 1 for normal, -1 for anomaly

  NilmApplianceState({
    required this.name,
    required this.isOn,
    required this.activePowerW,
    required this.runtimeSeconds,
    required this.energyKWh,
    required this.confidence,
    required this.healthScore,
  });

  factory NilmApplianceState.fromJson(String name, Map<String, dynamic> json) {
    final stateStr = (json['state'] ?? 'OFF').toString().toUpperCase();
    return NilmApplianceState(
      name: name,
      isOn: stateStr == 'ON',
      activePowerW: (json['active_power_w'] as num?)?.toDouble() ?? 0.0,
      runtimeSeconds: (json['runtime_seconds'] as num?)?.toInt() ?? 0,
      energyKWh: (json['energy_kwh'] as num?)?.toDouble() ?? 0.0,
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.0,
      healthScore: (json['health_score'] as num?)?.toInt() ?? 1,
    );
  }
}

/// Overall summary state returned by http://localhost:8080/api/state
class NilmBackendState {
  final bool isConnected;
  final Map<String, NilmApplianceState> appliances;
  final double totalActivePowerW;
  final int activeAppliancesCount;
  final double todayEnergyKWh;
  final double lightingPowerW;
  final double fanPowerW;

  NilmBackendState({
    required this.isConnected,
    required this.appliances,
    required this.totalActivePowerW,
    required this.activeAppliancesCount,
    required this.todayEnergyKWh,
    required this.lightingPowerW,
    required this.fanPowerW,
  });

  factory NilmBackendState.fromJson(Map<String, dynamic> json) {
    final rawAppliances = json['appliances'] as Map<String, dynamic>? ?? {};
    final parsedAppliances = <String, NilmApplianceState>{};

    rawAppliances.forEach((key, val) {
      if (val is Map<String, dynamic>) {
        parsedAppliances[key] = NilmApplianceState.fromJson(key, val);
      }
    });

    final stats = json['stats'] as Map<String, dynamic>? ?? {};
    final loadGroups = json['load_groups'] as Map<String, dynamic>? ?? {};

    return NilmBackendState(
      isConnected: json['connected'] == true,
      appliances: parsedAppliances,
      totalActivePowerW: (stats['total_active_power_w'] as num?)?.toDouble() ?? 0.0,
      activeAppliancesCount: (stats['active_appliances'] as num?)?.toInt() ?? 0,
      todayEnergyKWh: (stats['today_energy_kwh'] as num?)?.toDouble() ?? 0.0,
      lightingPowerW: (loadGroups['lighting_power_w'] as num?)?.toDouble() ?? 0.0,
      fanPowerW: (loadGroups['fan_power_w'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

/// Service that communicates with the Python NILM backend
class NilmBackendService {
  /// Resolves the correct backend URL depending on the platform:
  /// - Android Emulator uses 10.0.2.2 (alias to host PC)
  /// - Web / Windows desktop uses localhost
  static String get defaultBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:8080';
    }
    try {
      if (Platform.isAndroid) {
        return 'http://10.0.2.2:8080';
      }
    } catch (_) {}
    return 'http://localhost:8080';
  }

  static Future<NilmBackendState?> fetchLiveState({String? customUrl}) async {
    final base = customUrl ?? defaultBaseUrl;
    final uri = Uri.parse('$base/api/state');

    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 2));
      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return NilmBackendState.fromJson(decoded);
      }
    } catch (_) {
      // Backend is offline or not yet started
    }
    return null;
  }
}

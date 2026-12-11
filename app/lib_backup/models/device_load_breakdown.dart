import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Representation of a single tracked appliance in Home Energy NILM
class TrackedAppliance {
  final String id;
  final String name;
  final String iconName; // 'snowflake', 'water_drop', 'kitchen', 'local_laundry_service', 'tv', 'refrigerator', 'microwave', 'lightbulb', 'mode_fan', 'laptop', 'router'
  final Color themeColor;
  final double baseKw;
  final bool isLarge; // For bento grid hierarchy
  final String runtimeStatus;
  final bool isOn;
  final String anomalyNote;
  final List<double> sparkline;

  const TrackedAppliance({
    required this.id,
    required this.name,
    required this.iconName,
    required this.themeColor,
    required this.baseKw,
    this.isLarge = false,
    required this.runtimeStatus,
    this.isOn = true,
    this.anomalyNote = '',
    this.sparkline = const [0.3, 0.4, 0.45, 0.6, 0.55, 0.8, 0.85, 0.9, 1.0],
  });

  TrackedAppliance copyWith({
    double? baseKw,
    bool? isOn,
    String? runtimeStatus,
    List<double>? sparkline,
  }) {
    return TrackedAppliance(
      id: id,
      name: name,
      iconName: iconName,
      themeColor: themeColor,
      baseKw: baseKw ?? this.baseKw,
      isLarge: isLarge,
      runtimeStatus: runtimeStatus ?? this.runtimeStatus,
      isOn: isOn ?? this.isOn,
      anomalyNote: anomalyNote,
      sparkline: sparkline ?? this.sparkline,
    );
  }
}

/// Device category breakdown for backwards compatibility & NILM estimation
class DeviceCategoryInfo {
  final String key;
  final String label;
  final String icon;
  final double baseWeight;
  final Color color;

  const DeviceCategoryInfo({
    required this.key,
    required this.label,
    required this.icon,
    required this.baseWeight,
    required this.color,
  });
}

class DeviceLoadItem {
  final DeviceCategoryInfo category;
  final double watts;
  final double percentage;

  const DeviceLoadItem({
    required this.category,
    required this.watts,
    required this.percentage,
  });
}

/// Estimator and appliance manager for Home Energy Dashboard matching office_power_dashboard.py
class DeviceLoadBreakdownEstimator {
  static const List<TrackedAppliance> defaultAppliances = [
    TrackedAppliance(
      id: 'laptops',
      name: 'Laptops / PCs / Chargers',
      iconName: 'laptop',
      themeColor: Color(0xFF22C55E), // Green (#22c55e from office_power_dashboard.py)
      baseKw: 0.42,
      isLarge: true,
      runtimeStatus: 'Workstations & Chargers active',
      isOn: true,
      sparkline: [0.35, 0.38, 0.40, 0.41, 0.42, 0.43, 0.42, 0.42, 0.42],
    ),
    TrackedAppliance(
      id: 'fans',
      name: 'Ceiling Fans',
      iconName: 'mode_fan',
      themeColor: Color(0xFF5B8DEF), // Blue (#5b8def from office_power_dashboard.py)
      baseKw: 0.30,
      isLarge: true,
      runtimeStatus: '4 units running',
      isOn: true,
      sparkline: [0.28, 0.30, 0.30, 0.29, 0.30, 0.30, 0.30, 0.30, 0.30],
    ),
    TrackedAppliance(
      id: 'lights',
      name: 'LED Tube Lights',
      iconName: 'lightbulb',
      themeColor: Color(0xFFFACC15), // Yellow (#facc15 from office_power_dashboard.py)
      baseKw: 0.12,
      isLarge: false,
      runtimeStatus: '6 LED tubes on',
      isOn: true,
      sparkline: [0.12, 0.12, 0.12, 0.12, 0.12, 0.12, 0.12, 0.12, 0.12],
    ),
  ];

  static final math.Random _random = math.Random();

  /// Scales appliance list according to live active power or prototype data
  List<TrackedAppliance> getScaledAppliances(double totalKw, [List<TrackedAppliance>? currentList]) {
    final list = currentList ?? defaultAppliances;
    if (totalKw <= 0.05) {
      return list;
    }

    final double defaultSum = list
        .where((a) => a.isOn)
        .fold(0.0, (sum, a) => sum + a.baseKw);

    final double multiplier = (defaultSum > 0) ? (totalKw / defaultSum) : 1.0;

    return list.map((app) {
      if (!app.isOn) return app;
      final jitter = (_random.nextDouble() * 0.04) - 0.02;
      final scaledKw = math.max(0.01, (app.baseKw * multiplier) + jitter);
      final newSparkline = List<double>.from(app.sparkline);
      newSparkline.removeAt(0);
      newSparkline.add(scaledKw);
      return app.copyWith(
        baseKw: scaledKw,
        sparkline: newSparkline,
      );
    }).toList();
  }

  // Categories matching office_power_dashboard.py
  static const List<DeviceCategoryInfo> categories = [
    DeviceCategoryInfo(
      key: 'laptops',
      label: 'LAPTOPS / PCs / CHARGERS',
      icon: '💻',
      baseWeight: 0.47,
      color: Color(0xFF22C55E),
    ),
    DeviceCategoryInfo(
      key: 'fans',
      label: 'FANS',
      icon: '🌀',
      baseWeight: 0.33,
      color: Color(0xFF5B8DEF),
    ),
    DeviceCategoryInfo(
      key: 'lights',
      label: 'LIGHTS',
      icon: '💡',
      baseWeight: 0.20,
      color: Color(0xFFFACC15),
    ),
  ];

  List<DeviceLoadItem> estimateBreakdown(double totalWatts) {
    final cleanTotal = math.max(0.0, totalWatts);
    double sumWeights = categories.fold(0.0, (s, c) => s + c.baseWeight);

    return categories.map((cat) {
      final watts = cleanTotal * (cat.baseWeight / sumWeights);
      final pct = cleanTotal > 0 ? (watts / cleanTotal * 100.0) : 0.0;
      return DeviceLoadItem(
        category: cat,
        watts: watts,
        percentage: pct,
      );
    }).toList();
  }
}

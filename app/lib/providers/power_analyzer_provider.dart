import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/power_data.dart';
import '../models/device_load_breakdown.dart';
import '../services/mqtt_service.dart';
import '../services/nilm_backend_service.dart';

enum DeckMode {
  bento,
  treemap,
  bubbles,
  physicsCards,
  twoByTwo,
  rankedList,
}

/// One power reading kept for the Meter graph.
class PowerSample {
  final DateTime time;
  final double watts;
  const PowerSample(this.time, this.watts);
}

/// A device switching on or off, shown on the Now timeline.
class DeviceEvent {
  final String deviceId;
  final String name;
  final String iconName;
  final Color color;
  final bool turnedOn;
  final double watts;
  final DateTime time;

  const DeviceEvent({
    required this.deviceId,
    required this.name,
    required this.iconName,
    required this.color,
    required this.turnedOn,
    required this.watts,
    required this.time,
  });
}

class AlarmEvent {
  final DateTime timestamp;
  final String title;
  final String description;
  final PowerHealthStatus severity;

  AlarmEvent({
    required this.timestamp,
    required this.title,
    required this.description,
    required this.severity,
  });
}

class HomeEnergyNotificationItem {
  final String id;
  final String title;
  final String description;
  final String timeAgo;
  final String section; // 'TODAY' or 'EARLIER'
  final IconData icon;
  final Color iconColor;

  HomeEnergyNotificationItem({
    required this.id,
    required this.title,
    required this.description,
    required this.timeAgo,
    required this.section,
    required this.icon,
    required this.iconColor,
  });
}

class MaintenanceTask {
  final String id;
  final String title;
  final String subtitle;
  bool isDone;

  MaintenanceTask({
    required this.id,
    required this.title,
    required this.subtitle,
    this.isDone = false,
  });
}

class PowerAnalyzerProvider extends ChangeNotifier {
  final MqttService _mqttService;
  late final StreamSubscription<PowerTelemetry> _telemetrySub;
  late final StreamSubscription<ConnectionStatus> _statusSub;

  PowerTelemetry _latestTelemetry = PowerTelemetry.initial();
  final List<PowerTelemetry> _history = [];
  static const int maxHistoryLength = 80;

  // Appliance Load Estimator
  final DeviceLoadBreakdownEstimator _estimator = DeviceLoadBreakdownEstimator();
  List<TrackedAppliance> _appliances = DeviceLoadBreakdownEstimator.defaultAppliances;

  // NILM AI Backend Service State
  Timer? _nilmPollTimer;
  NilmBackendState? _nilmState;
  NilmBackendState? get nilmState => _nilmState;
  bool get isNilmBackendOnline => _nilmState != null && _nilmState!.isConnected;

  // Deck Mode
  DeckMode _deckMode = DeckMode.treemap;
  DeckMode get deckMode => _deckMode;

  void setDeckMode(DeckMode mode) {
    _deckMode = mode;
    notifyListeners();
  }

  // Energy & Cost Tracking
  static const String _prefKeyAccumulatedEnergy = 'accumulated_energy_kwh';
  double _accumulatedEnergyKWh = 0.615; // 615.0 Wh
  final double _energyScore = 82.0;
  final int _streakDays = 3;
  final double _costPerKwh = 6.0; // ₹6/unit (Slab 2)
  DateTime? _lastEnergyIntegrationTime;

  // Oscilloscope Settings
  bool _isScopeFrozen = false;
  int _scopeCycles = 4;
  bool _showCh1Current = true;
  bool _showCh2Voltage = true;
  bool _showScopeGlow = true;
  bool _showScopeGrid = true;
  double _ch1Scale = 1.0;
  double _ch2Scale = 1.0;
  bool _harmonicsShowPercent = false;

  // Alarms & Legacy Events
  final List<AlarmEvent> _alarms = [];
  final List<HomeEnergyNotificationItem> _notifications = [
    HomeEnergyNotificationItem(
      id: '1',
      title: 'Refrigerator running hot',
      description: 'Drawing 3× its usual power. Might be worth a look.',
      timeAgo: '12 min ago',
      section: 'TODAY',
      icon: Icons.error_outline,
      iconColor: const Color(0xFFFF6B6B),
    ),
    HomeEnergyNotificationItem(
      id: '2',
      title: 'Voltage spike detected',
      description: 'Mains hit 258V for 4 seconds — just under your over-voltage limit. Review thresholds.',
      timeAgo: '1 hr ago',
      section: 'TODAY',
      icon: Icons.bolt,
      iconColor: const Color(0xFFFFC857),
    ),
    HomeEnergyNotificationItem(
      id: '3',
      title: '3 devices need your help',
      description: 'We caught some new activity but aren\'t fully sure whose it is. Two taps to teach us.',
      timeAgo: '3 hr ago',
      section: 'TODAY',
      icon: Icons.sync_alt,
      iconColor: const Color(0xFF9A9FEA),
    ),
    HomeEnergyNotificationItem(
      id: '4',
      title: 'Sneak peek: neighborhood comparison',
      description: 'We\'re starting to see how homes like yours compare. Peek at it now.',
      timeAgo: 'Yesterday',
      section: 'EARLIER',
      icon: Icons.people_outline,
      iconColor: const Color(0xFF2DE2B0),
    ),
    HomeEnergyNotificationItem(
      id: '5',
      title: 'Your weekly report card is in',
      description: 'Spoiler: your AC has some explaining to do.',
      timeAgo: '2 days ago',
      section: 'EARLIER',
      icon: Icons.wb_sunny_outlined,
      iconColor: const Color(0xFFFFC857),
    ),
  ];

  // Maintenance Tasks
  final List<MaintenanceTask> _maintenanceTasks = [
    MaintenanceTask(
      id: 'm1',
      title: 'Clean fridge coils',
      subtitle: 'Last done 4 months ago — due now',
    ),
    MaintenanceTask(
      id: 'm2',
      title: 'Replace AC filter',
      subtitle: 'Recommended every 30 days',
    ),
    MaintenanceTask(
      id: 'm3',
      title: 'Descale water heater',
      subtitle: 'Annual · last done 11 months ago',
    ),
  ];

  // Sensor Training Gamification
  int _sensorXp = 62;
  int _sensorLevel = 2;
  int _sensorQuestionsLeft = 3;

  // User Profile & Session Persistence Keys
  static const String _prefKeyIsLoggedIn = 'auth_is_logged_in';
  static const String _prefKeyUserName = 'auth_user_name';
  static const String _prefKeyUserEmail = 'auth_user_email';
  static const String _prefKeyUserPassword = 'auth_user_password';

  String _userName = 'Alex';
  String _userEmail = 'alex@grindsync.io';
  String _userPassword = '';
  bool _isLoggedIn = true;
  bool _isSessionLoaded = false;

  // Settings & Preferences
  bool _pushNotifications = true;
  bool _anomalyAlerts = true;
  final String _currency = 'INR';
  final String _currencySymbol = '₹';
  final String _powerUnits = 'kW';
  final String _connectedMeter = 'Main panel · 32A';
  final int _trackedApplianceCount = 11;
  bool _whisperOptIn = true;
  final int _whisperNearbyCount = 2;

  // Advanced Alert Limits
  final double _overVoltageAlert = 260.0;
  final double _lowVoltageAlert = 180.0;
  final double _freqLowBand = 47.5;
  final double _freqHighBand = 52.5;
  final double _overCurrentAlert = 16.0;
  final double _pfAlertThreshold = 0.90;
  final double _vThdAlertThreshold = 5.0;
  final double _iThdAlertThreshold = 8.0;

  // Diagnostics & Stats
  double _minVoltage = 999.0;
  double _maxVoltage = 0.0;
  double _maxCurrent = 0.0;
  double _peakPower = 0.0;

  // Theme Mode
  ThemeMode _themeMode = ThemeMode.dark;

  PowerAnalyzerProvider({MqttService? mqttService})
      : _mqttService = mqttService ?? MqttService() {
    _telemetrySub = _mqttService.telemetryStream.listen(_onNewTelemetry);
    _statusSub = _mqttService.statusStream.listen((_) => notifyListeners());
    _loadSavedSession();
    _startNilmPolling();
  }

  void _startNilmPolling() {
    _pollNilmBackend();
    _nilmPollTimer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      _pollNilmBackend();
    });
  }

  Future<void> _pollNilmBackend() async {
    final state = await NilmBackendService.fetchLiveState();
    if (state != null) {
      _nilmState = state;
      _updateAppliancesFromNilm(state);
      notifyListeners();
    } else {
      if (_nilmState != null) {
        _nilmState = null;
        notifyListeners();
      }
    }
  }

  void _updateAppliancesFromNilm(NilmBackendState state) {
    final Map<String, NilmApplianceState> apps = state.appliances;
    final List<TrackedAppliance> updated = [];

    // 1. Ceiling Fan
    final fan = apps['Ceiling_fan'];
    updated.add(TrackedAppliance(
      id: 'fan',
      name: 'Ceiling Fan',
      iconName: 'mode_fan',
      themeColor: const Color(0xFF2DE2B0),
      baseKw: fan != null && fan.isOn ? (fan.activePowerW / 1000.0) : 0.058,
      isOn: fan?.isOn ?? false,
      runtimeStatus: fan != null && fan.isOn ? '${fan.runtimeSeconds ~/ 60}m active' : 'Standby',
      anomalyNote: fan?.healthScore == -1 ? 'Health Warning' : '',
    ));

    // 2. LED Tube
    final tube = apps['Led_tube'];
    updated.add(TrackedAppliance(
      id: 'led_tube',
      name: 'LED Tube Light',
      iconName: 'lightbulb',
      themeColor: const Color(0xFFFFC857),
      baseKw: tube != null && tube.isOn ? (tube.activePowerW / 1000.0) : 0.024,
      isOn: tube?.isOn ?? false,
      runtimeStatus: tube != null && tube.isOn ? '${tube.runtimeSeconds ~/ 60}m active' : 'Standby',
      anomalyNote: tube?.healthScore == -1 ? 'Health Warning' : '',
    ));

    // 3. Laptop Charger
    final laptop = apps['laptop_charger_1'];
    updated.add(TrackedAppliance(
      id: 'laptop',
      name: 'Laptop Workstation',
      iconName: 'laptop',
      themeColor: const Color(0xFF9A9FEA),
      baseKw: laptop != null && laptop.isOn ? (laptop.activePowerW / 1000.0) : 0.045,
      isOn: laptop?.isOn ?? false,
      runtimeStatus: laptop != null && laptop.isOn ? '${laptop.runtimeSeconds ~/ 60}m active' : 'Standby',
      anomalyNote: laptop?.healthScore == -1 ? 'Health Warning' : '',
    ));

    // Append other unmodeled default appliances in standby so the dashboard stays rich
    for (final def in DeviceLoadBreakdownEstimator.defaultAppliances) {
      if (def.id != 'fan' && def.id != 'led_tube' && def.id != 'laptop') {
        updated.add(def.copyWith(isOn: false, baseKw: 0.0, runtimeStatus: 'Standby'));
      }
    }

    _setAppliances(updated);
  }

  Future<void> _loadSavedSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool loggedIn = prefs.getBool(_prefKeyIsLoggedIn) ?? false;
      final String? savedName = prefs.getString(_prefKeyUserName);
      final String? savedEmail = prefs.getString(_prefKeyUserEmail);
      final String? savedPassword = prefs.getString(_prefKeyUserPassword);
      final double? savedEnergy = prefs.getDouble(_prefKeyAccumulatedEnergy);

      if (savedEnergy != null && savedEnergy > 0) {
        _accumulatedEnergyKWh = savedEnergy > 50 ? (savedEnergy / 1000.0) : savedEnergy;
      }

      if (loggedIn && savedName != null && savedName.isNotEmpty) {
        _isLoggedIn = true;
        _userName = savedName;
        _userEmail = savedEmail ?? '';
        _userPassword = savedPassword ?? '';
      }
    } catch (e) {
      debugPrint('Error loading saved auth session: $e');
    } finally {
      _isSessionLoaded = true;
      notifyListeners();
    }
  }

  Future<void> _saveAccumulatedEnergy() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_prefKeyAccumulatedEnergy, _accumulatedEnergyKWh);
    } catch (_) {}
  }

  // Getters
  MqttService get mqttService => _mqttService;
  PowerTelemetry get latest => _latestTelemetry;
  List<PowerTelemetry> get history => List.unmodifiable(_history);
  ConnectionStatus get connectionStatus => _mqttService.status;
  bool get isConnected => connectionStatus == ConnectionStatus.connected;
  String get errorMessage => _mqttService.errorMessage;
  int get packetCount => _mqttService.packetCount;
  MqttConfig get config => _mqttService.config;
  SimulationScenario get simulationScenario => _mqttService.simulationScenario;

  List<TrackedAppliance> get appliances => _appliances;
  List<HomeEnergyNotificationItem> get notifications => List.unmodifiable(_notifications);
  List<AlarmEvent> get alarms => List.unmodifiable(_alarms);
  List<MaintenanceTask> get maintenanceTasks => _maintenanceTasks;

  int get sensorXp => _sensorXp;
  int get sensorLevel => _sensorLevel;
  int get sensorQuestionsLeft => _sensorQuestionsLeft;

  ThemeMode get themeMode => _themeMode;
  bool get isDarkMode => _themeMode == ThemeMode.dark;

  String get userName => _userName.isEmpty ? 'Alex' : _userName;
  String get userEmail => _userEmail.isEmpty ? 'user@homeenergy.io' : _userEmail;
  String get userPassword => _userPassword;
  bool get isLoggedIn => _isLoggedIn;
  bool get isSessionLoaded => _isSessionLoaded;

  Future<void> login(String name, [String email = '', String password = '']) async {
    _userName = name.trim();
    _userEmail = email.trim();
    _userPassword = password;
    _isLoggedIn = true;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKeyIsLoggedIn, true);
      await prefs.setString(_prefKeyUserName, _userName);
      await prefs.setString(_prefKeyUserEmail, _userEmail);
      await prefs.setString(_prefKeyUserPassword, _userPassword);
    } catch (e) {
      debugPrint('Error saving auth session: $e');
    }
  }

  Future<void> logout() async {
    _userName = '';
    _userEmail = '';
    _userPassword = '';
    _isLoggedIn = false;
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKeyIsLoggedIn, false);
      await prefs.remove(_prefKeyUserName);
      await prefs.remove(_prefKeyUserEmail);
      await prefs.remove(_prefKeyUserPassword);
    } catch (e) {
      debugPrint('Error clearing auth session: $e');
    }
  }

  Future<void> setUserName(String name) async {
    _userName = name.trim();
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyUserName, _userName);
    } catch (e) {
      debugPrint('Error updating user name in prefs: $e');
    }
  }

  Future<void> setUserEmail(String email) async {
    _userEmail = email.trim();
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyUserEmail, _userEmail);
    } catch (e) {
      debugPrint('Error updating user email in prefs: $e');
    }
  }

  Future<void> setUserProfile(String name, String email) async {
    _userName = name.trim();
    _userEmail = email.trim();
    notifyListeners();

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyUserName, _userName);
      await prefs.setString(_prefKeyUserEmail, _userEmail);
    } catch (e) {
      debugPrint('Error updating user profile in prefs: $e');
    }
  }

  double get accumulatedEnergyKWh => _accumulatedEnergyKWh;
  double get accumulatedEnergyWh => _accumulatedEnergyKWh * 1000.0;
  double get energyScore => _energyScore;
  int get streakDays => _streakDays;
  double get todayCost => _accumulatedEnergyKWh * _costPerKwh;
  String get currencySymbol => _currencySymbol;
  String get currency => _currency;
  String get powerUnits => _powerUnits;
  String get connectedMeter => _connectedMeter;
  int get trackedApplianceCount => _trackedApplianceCount;
  bool get pushNotifications => _pushNotifications;
  bool get anomalyAlerts => _anomalyAlerts;
  bool get whisperOptIn => _whisperOptIn;
  int get whisperNearbyCount => _whisperNearbyCount;

  // Advanced electrical thresholds
  double get overVoltageAlert => _overVoltageAlert;
  double get lowVoltageAlert => _lowVoltageAlert;
  double get freqLowBand => _freqLowBand;
  double get freqHighBand => _freqHighBand;
  double get overCurrentAlert => _overCurrentAlert;
  double get pfAlertThreshold => _pfAlertThreshold;
  double get vThdAlertThreshold => _vThdAlertThreshold;
  double get iThdAlertThreshold => _iThdAlertThreshold;

  // Scope getters
  bool get isScopeFrozen => _isScopeFrozen;
  int get scopeCycles => _scopeCycles;
  bool get showCh1Current => _showCh1Current;
  bool get showCh2Voltage => _showCh2Voltage;
  bool get showScopeGlow => _showScopeGlow;
  bool get showScopeGrid => _showScopeGrid;
  double get ch1Scale => _ch1Scale;
  double get ch2Scale => _ch2Scale;
  bool get harmonicsShowPercent => _harmonicsShowPercent;

  double get minVoltage => _minVoltage == 999.0 ? 0.0 : _minVoltage;
  double get maxVoltage => _maxVoltage;
  double get maxCurrent => _maxCurrent;
  double get peakPower => _peakPower;

  // Live Power in kW
  double get currentLiveKw {
    if (_latestTelemetry.realPowerR > 0) {
      return _latestTelemetry.realPowerR / 1000.0;
    }
    return 1.31;
  }

  void toggleTheme() {
    _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
  }

  void setThemeMode(ThemeMode mode) {
    _themeMode = mode;
    notifyListeners();
  }

  void togglePushNotifications(bool val) {
    _pushNotifications = val;
    notifyListeners();
  }

  void toggleAnomalyAlerts(bool val) {
    _anomalyAlerts = val;
    notifyListeners();
  }

  void toggleWhisperOptIn(bool val) {
    _whisperOptIn = val;
    notifyListeners();
  }

  void toggleMaintenanceDone(String id) {
    final idx = _maintenanceTasks.indexWhere((t) => t.id == id);
    if (idx != -1) {
      _maintenanceTasks[idx].isDone = !_maintenanceTasks[idx].isDone;
      notifyListeners();
    }
  }

  void answerSensorTraining(bool correct) {
    if (_sensorQuestionsLeft > 0) {
      _sensorQuestionsLeft--;
      _sensorXp += correct ? 15 : 5;
      if (_sensorXp >= 100) {
        _sensorLevel++;
        _sensorXp = _sensorXp % 100;
      }
      notifyListeners();
    }
  }

  void _onNewTelemetry(PowerTelemetry telemetry) {
    if (!_isScopeFrozen) {
      _latestTelemetry = telemetry;
    }

    _history.add(telemetry);
    if (_history.length > maxHistoryLength) {
      _history.removeAt(0);
    }

    final currentKw = telemetry.realPowerR > 0 ? (telemetry.realPowerR / 1000.0) : 1.32;
    if (telemetry.realPowerR > 0) _logPower(telemetry.realPowerR);
    if (_nilmState == null) {
      _setAppliances(_estimator.getScaledAppliances(currentKw, _appliances));
    }

    final now = DateTime.now();
    if (_lastEnergyIntegrationTime != null) {
      final dtSeconds = now.difference(_lastEnergyIntegrationTime!).inMilliseconds / 1000.0;
      if (dtSeconds > 0 && dtSeconds < 30) {
        final hours = dtSeconds / 3600.0;
        final powerWatts = telemetry.realPowerR > 0 ? telemetry.realPowerR : (currentKw * 1000.0);
        final deltaKwh = (powerWatts * hours) / 1000.0;
        if (deltaKwh > 0) {
          _accumulatedEnergyKWh += deltaKwh;
          _saveAccumulatedEnergy();
        }
      }
    }
    _lastEnergyIntegrationTime = now;

    if (telemetry.voltageR > 0) {
      _minVoltage = math.min(_minVoltage, telemetry.voltageR);
      _maxVoltage = math.max(_maxVoltage, telemetry.voltageR);
    }
    _maxCurrent = math.max(_maxCurrent, telemetry.currentR);
    _peakPower = math.max(_peakPower, telemetry.realPowerR);

    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Sense-style data: power log, device events, Always On, names, notifications
  // ---------------------------------------------------------------------------
  static const int maxPowerLog = 21600; // ~6 h at one sample per second
  final List<PowerSample> _powerLog = [];
  final List<DeviceEvent> _deviceEvents = [];
  final Map<String, String> _customNames = {};
  final Set<String> _notifyDeviceIds = {};
  double _monthlyGoalKwh = 300;

  List<PowerSample> get powerLog => List.unmodifiable(_powerLog);
  List<DeviceEvent> get deviceEvents => List.unmodifiable(_deviceEvents);
  double get costPerKwh => _costPerKwh;
  double get monthlyGoalKwh => _monthlyGoalKwh;

  /// Live whole-home power in watts.
  double get liveWatts => _latestTelemetry.realPowerR > 0 ? _latestTelemetry.realPowerR : 0.0;

  /// Lowest sustained power seen (10th percentile of the log) = standby load.
  double get alwaysOnWatts {
    if (_powerLog.length < 10) return 0.0;
    final sorted = _powerLog.map((e) => e.watts).toList()..sort();
    return sorted[(sorted.length * 0.1).floor()];
  }

  /// Average power over the log, used for monthly projections.
  double get averageWatts {
    if (_powerLog.isEmpty) return liveWatts;
    return _powerLog.fold<double>(0, (a, e) => a + e.watts) / _powerLog.length;
  }

  double get projectedMonthKwh => averageWatts * 24 * 30 / 1000.0;
  double get projectedMonthCost => projectedMonthKwh * _costPerKwh;

  String applianceName(TrackedAppliance a) => _customNames[a.id] ?? a.name;

  void renameAppliance(String id, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      _customNames.remove(id);
    } else {
      _customNames[id] = trimmed;
    }
    notifyListeners();
  }

  bool isDeviceNotifyOn(String id) => _notifyDeviceIds.contains(id);

  void setDeviceNotify(String id, bool on) {
    if (on) {
      _notifyDeviceIds.add(id);
    } else {
      _notifyDeviceIds.remove(id);
    }
    notifyListeners();
  }

  void setMonthlyGoal(double kwh) {
    _monthlyGoalKwh = kwh;
    notifyListeners();
  }

  void _setAppliances(List<TrackedAppliance> next) {
    final previous = {for (final a in _appliances) a.id: a};
    final now = DateTime.now();
    for (final a in next) {
      final before = previous[a.id];
      if (before != null && before.isOn != a.isOn) {
        final event = DeviceEvent(
          deviceId: a.id,
          name: applianceName(a),
          iconName: a.iconName,
          color: a.themeColor,
          turnedOn: a.isOn,
          watts: (a.isOn ? a.baseKw : before.baseKw) * 1000.0,
          time: now,
        );
        _deviceEvents.insert(0, event);
        if (_deviceEvents.length > 200) _deviceEvents.removeLast();
        if (_notifyDeviceIds.contains(a.id)) {
          _notifications.insert(
            0,
            HomeEnergyNotificationItem(
              id: 'dev_${now.millisecondsSinceEpoch}',
              title: '${event.name} turned ${a.isOn ? 'on' : 'off'}',
              description: a.isOn
                  ? 'Drawing about ${event.watts.round()} W.'
                  : 'It was drawing about ${event.watts.round()} W.',
              timeAgo: 'Just now',
              section: 'TODAY',
              icon: a.isOn ? Icons.power_rounded : Icons.power_off_rounded,
              iconColor: a.themeColor,
            ),
          );
        }
      }
    }
    _appliances = next;
  }

  void _logPower(double watts) {
    _powerLog.add(PowerSample(DateTime.now(), watts));
    if (_powerLog.length > maxPowerLog) _powerLog.removeAt(0);
  }

  void addAppliance(TrackedAppliance appliance) {
    _setAppliances([appliance, ..._appliances]);
    notifyListeners();
  }

  void removeAppliance(String id) {
    _setAppliances(_appliances.where((a) => a.id != id).toList());
    notifyListeners();
  }

  void toggleAppliance(String id) {
    _setAppliances(_appliances.map((a) {
      if (a.id == id) {
        return a.copyWith(isOn: !a.isOn);
      }
      return a;
    }).toList());
    notifyListeners();
  }

  void clearAlarms() {
    _alarms.clear();
    notifyListeners();
  }

  Future<void> connect([MqttConfig? config]) async {
    await _mqttService.connect(config);
  }

  Future<void> disconnect() async {
    await _mqttService.disconnect();
  }

  void startSimulation([SimulationScenario scenario = SimulationScenario.dynamicFluctuating]) {
    _mqttService.startSimulation(scenario);
  }

  void setSimulationScenario(SimulationScenario scenario) {
    _mqttService.setSimulationScenario(scenario);
    notifyListeners();
  }

  void toggleScopeFreeze() {
    _isScopeFrozen = !_isScopeFrozen;
    notifyListeners();
  }

  void setScopeCycles(int cycles) {
    _scopeCycles = cycles;
    notifyListeners();
  }

  void toggleCh1Current() {
    _showCh1Current = !_showCh1Current;
    notifyListeners();
  }

  void toggleCh2Voltage() {
    _showCh2Voltage = !_showCh2Voltage;
    notifyListeners();
  }

  void toggleScopeGlow() {
    _showScopeGlow = !_showScopeGlow;
    notifyListeners();
  }

  void toggleScopeGrid() {
    _showScopeGrid = !_showScopeGrid;
    notifyListeners();
  }

  void setCh1Scale(double scale) {
    _ch1Scale = scale.clamp(0.2, 5.0);
    notifyListeners();
  }

  void setCh2Scale(double scale) {
    _ch2Scale = scale.clamp(0.2, 5.0);
    notifyListeners();
  }

  void toggleHarmonicsPercent() {
    _harmonicsShowPercent = !_harmonicsShowPercent;
    notifyListeners();
  }

  void resetEnergyCounter() {
    _accumulatedEnergyKWh = 0.0;
    _lastEnergyIntegrationTime = DateTime.now();
    notifyListeners();
  }

  @override
  void dispose() {
    _nilmPollTimer?.cancel();
    _telemetrySub.cancel();
    _statusSub.cancel();
    _mqttService.dispose();
    super.dispose();
  }
}

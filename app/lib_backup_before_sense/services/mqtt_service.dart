import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import '../models/power_data.dart';
import 'mqtt_client_factory.dart';

enum ConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  error,
  simulating,
}

enum SimulationScenario {
  standardLinear,
  smpsNonLinear,
  inductiveMotor,
  capacitiveFilter,
  dynamicFluctuating,
}

class MqttConfig {
  final String broker;
  final int port;
  final String topic;
  final String clientId;
  final String? username;
  final String? password;
  final bool useWebSocket;

  const MqttConfig({
    this.broker = "98.130.58.226",
    this.port = 1883,
    this.topic = "power/meter/meter_3ph/data",
    this.clientId = "flutter_power_analyzer",
    this.username,
    this.password,
    this.useWebSocket = false,
  });

  MqttConfig copyWith({
    String? broker,
    int? port,
    String? topic,
    String? clientId,
    String? username,
    String? password,
    bool? useWebSocket,
  }) {
    return MqttConfig(
      broker: broker ?? this.broker,
      port: port ?? this.port,
      topic: topic ?? this.topic,
      clientId: clientId ?? this.clientId,
      username: username ?? this.username,
      password: password ?? this.password,
      useWebSocket: useWebSocket ?? this.useWebSocket,
    );
  }
}

class MqttService {
  MqttClient? _client;
  MqttConfig _config = const MqttConfig();

  final _telemetryController = StreamController<PowerTelemetry>.broadcast();
  final _statusController = StreamController<ConnectionStatus>.broadcast();
  final _rawJsonController = StreamController<String>.broadcast();

  ConnectionStatus _status = ConnectionStatus.disconnected;
  String _errorMessage = "";
  int _packetCount = 0;
  DateTime? _lastPacketTime;

  // Simulator
  Timer? _simulatorTimer;
  SimulationScenario _currentScenario = SimulationScenario.dynamicFluctuating;
  double _simTime = 0.0;

  Stream<PowerTelemetry> get telemetryStream => _telemetryController.stream;
  Stream<ConnectionStatus> get statusStream => _statusController.stream;
  Stream<String> get rawJsonStream => _rawJsonController.stream;

  ConnectionStatus get status => _status;
  String get errorMessage => _errorMessage;
  MqttConfig get config => _config;
  int get packetCount => _packetCount;
  DateTime? get lastPacketTime => _lastPacketTime;
  SimulationScenario get simulationScenario => _currentScenario;

  void updateConfig(MqttConfig newConfig) {
    _config = newConfig;
  }

  void _setStatus(ConnectionStatus newStatus, [String error = ""]) {
    _status = newStatus;
    _errorMessage = error;
    _statusController.add(newStatus);
  }

  /// Connect to physical/remote MQTT broker
  Future<void> connect([MqttConfig? newConfig]) async {
    if (newConfig != null) {
      _config = newConfig;
    }

    stopSimulation();
    _setStatus(ConnectionStatus.connecting);

    final uniqueClientId = '${_config.clientId}_${math.Random().nextInt(10000)}';

    try {
      _client = createMqttClient(
        _config.broker,
        uniqueClientId,
        _config.port,
        useWebSocket: _config.useWebSocket,
      );

      _client!.logging(on: false);
      _client!.keepAlivePeriod = 30;
      _client!.autoReconnect = true;
      _client!.resubscribeOnAutoReconnect = true;
      _client!.onDisconnected = _onDisconnected;
      _client!.onConnected = _onConnected;
      _client!.onAutoReconnected = _onAutoReconnected;
      _client!.onAutoReconnect = _onAutoReconnect;

      final connMessage = MqttConnectMessage()
          .withClientIdentifier(uniqueClientId)
          .startClean()
          .withWillQos(MqttQos.atLeastOnce);

      if (_config.username != null && _config.username!.isNotEmpty) {
        connMessage.authenticateAs(_config.username!, _config.password ?? '');
      }

      _client!.connectionMessage = connMessage;

      final connResult = await _client!.connect().timeout(const Duration(seconds: 6));
      if (connResult?.state == MqttConnectionState.connected) {
        _subscribeTopic();
      } else {
        _setStatus(ConnectionStatus.error, "Connection state: ${connResult?.state}");
        _client?.disconnect();
        startSimulation();
      }
    } catch (e) {
      _setStatus(ConnectionStatus.error, "Connection error: $e");
      _client?.disconnect();
      // Graceful fallback to dynamic fluctuating simulation so telemetry is always alive
      startSimulation();
    }
  }

  void _subscribeTopic() {
    if (_client?.connectionStatus?.state == MqttConnectionState.connected) {
      _client!.subscribe(_config.topic, MqttQos.atMostOnce);
      _setStatus(ConnectionStatus.connected);

      _client!.updates?.listen((List<MqttReceivedMessage<MqttMessage>> messages) {
        for (final msg in messages) {
          final recMessage = msg.payload as MqttPublishMessage;
          final payloadStr = MqttPublishPayload.bytesToStringAsString(recMessage.payload.message);
          _handleRawPayload(payloadStr);
        }
      });
    }
  }

  void _handleRawPayload(String payloadStr) {
    try {
      _rawJsonController.add(payloadStr);
      final jsonMap = jsonDecode(payloadStr) as Map<String, dynamic>;
      final telemetry = PowerTelemetry.fromJson(jsonMap);
      _packetCount++;
      _lastPacketTime = DateTime.now();
      _telemetryController.add(telemetry);
    } catch (e) {
      debugPrint("Telemetry JSON decode error: $e");
    }
  }

  void _onConnected() {
    _subscribeTopic();
  }

  void _onDisconnected() {
    if (_status != ConnectionStatus.simulating) {
      _setStatus(ConnectionStatus.disconnected);
    }
  }

  void _onAutoReconnect() {
    _setStatus(ConnectionStatus.reconnecting);
  }

  void _onAutoReconnected() {
    _setStatus(ConnectionStatus.connected);
  }

  Future<void> disconnect() async {
    stopSimulation();
    try {
      _client?.disconnect();
    } catch (_) {}
    _setStatus(ConnectionStatus.disconnected);
  }

  // ============================================================
  // SIMULATION & OFFLINE TEST RIG GENERATOR
  // ============================================================

  void startSimulation([SimulationScenario scenario = SimulationScenario.dynamicFluctuating]) {
    disconnect();
    _currentScenario = scenario;
    _setStatus(ConnectionStatus.simulating);
    _simulatorTimer?.cancel();
    _simTime = 0.0;

    _simulatorTimer = Timer.periodic(const Duration(milliseconds: 300), (timer) {
      _simTime += 0.3;
      final mockData = _generateMockPayload(_currentScenario, _simTime);
      final jsonStr = jsonEncode(mockData);
      _handleRawPayload(jsonStr);
    });
  }

  void setSimulationScenario(SimulationScenario scenario) {
    _currentScenario = scenario;
  }

  void stopSimulation() {
    _simulatorTimer?.cancel();
    _simulatorTimer = null;
  }

  Map<String, dynamic> _generateMockPayload(SimulationScenario scenario, double t) {
    final rand = math.Random();
    final jitter = (rand.nextDouble() - 0.5) * 0.4;
    final freqJitter = (rand.nextDouble() - 0.5) * 0.04;

    double freq = 50.0 + freqJitter;
    double voltage = 231.0 + math.sin(t * 0.1) * 3.0 + jitter;
    double current = 4.5;
    double pf = 0.94;
    double phaseAngle = -18.0;
    double crestFactor = 1.45;
    double thdVoltage = 3.2 + (rand.nextDouble() * 0.3);
    double thdCurrent = 4.8;

    Map<String, String> harmonics = {};

    switch (scenario) {
      case SimulationScenario.standardLinear:
        current = 5.2 + math.sin(t * 0.2) * 0.5 + jitter;
        pf = 0.99;
        phaseAngle = -3.5 + jitter;
        crestFactor = 1.414 + (rand.nextDouble() * 0.04);
        thdCurrent = 2.1 + (rand.nextDouble() * 0.3);
        harmonics = {
          "IR_H1": "${(current * 0.999).toStringAsFixed(3)}<0.0",
          "IR_H3": "${(0.04 + rand.nextDouble() * 0.02).toStringAsFixed(3)}<12.0",
          "IR_H5": "${(0.03 + rand.nextDouble() * 0.01).toStringAsFixed(3)}<-24.0",
          "IR_H7": "0.015<5.0",
          "IR_H9": "0.008<0.0",
          "IR_H11": "0.005<0.0",
          "IR_H13": "0.003<0.0",
          "IR_H15": "0.002<0.0",
        };
        break;

      case SimulationScenario.smpsNonLinear:
        current = 3.8 + math.sin(t * 0.3) * 0.3;
        pf = 0.72;
        phaseAngle = -12.0;
        crestFactor = 2.45 + (rand.nextDouble() * 0.15);
        thdCurrent = 28.6 + (rand.nextDouble() * 1.5);
        harmonics = {
          "IR_H1": "${(current * 0.92).toStringAsFixed(3)}<0.0",
          "IR_H3": "${(current * 0.28).toStringAsFixed(3)}<165.0",
          "IR_H5": "${(current * 0.18).toStringAsFixed(3)}<-45.0",
          "IR_H7": "${(current * 0.11).toStringAsFixed(3)}<75.0",
          "IR_H9": "${(current * 0.07).toStringAsFixed(3)}<-120.0",
          "IR_H11": "${(current * 0.05).toStringAsFixed(3)}<30.0",
          "IR_H13": "${(current * 0.03).toStringAsFixed(3)}<-60.0",
          "IR_H15": "${(current * 0.02).toStringAsFixed(3)}<10.0",
        };
        break;

      case SimulationScenario.inductiveMotor:
        current = 8.5 + math.sin(t * 0.15) * 1.2;
        pf = 0.76;
        phaseAngle = -40.5 + (math.sin(t * 0.5) * 2.0);
        crestFactor = 1.48;
        thdCurrent = 6.8 + (rand.nextDouble() * 0.6);
        harmonics = {
          "IR_H1": "${(current * 0.99).toStringAsFixed(3)}<0.0",
          "IR_H3": "${(current * 0.04).toStringAsFixed(3)}<35.0",
          "IR_H5": "${(current * 0.06).toStringAsFixed(3)}<-55.0",
          "IR_H7": "${(current * 0.03).toStringAsFixed(3)}<60.0",
        };
        break;

      case SimulationScenario.capacitiveFilter:
        current = 3.2 + math.sin(t * 0.4) * 0.4;
        pf = 0.88;
        phaseAngle = 28.5 + (math.sin(t * 0.3) * 1.5);
        crestFactor = 1.35;
        thdCurrent = 4.2 + (rand.nextDouble() * 0.5);
        harmonics = {
          "IR_H1": "${(current * 0.995).toStringAsFixed(3)}<0.0",
          "IR_H3": "${(current * 0.03).toStringAsFixed(3)}<-40.0",
          "IR_H5": "${(current * 0.04).toStringAsFixed(3)}<30.0",
        };
        break;

      case SimulationScenario.dynamicFluctuating:
        final cycle = (t % 40.0) / 40.0;
        if (cycle < 0.25) {
          current = 4.8 + math.sin(t * 0.4) * 0.8;
          pf = 0.94;
          phaseAngle = -19.5;
          thdCurrent = 5.2;
        } else if (cycle < 0.50) {
          current = 8.6 + math.sin(t * 0.2) * 1.5;
          pf = 0.74;
          phaseAngle = -42.0;
          thdCurrent = 8.5;
        } else if (cycle < 0.75) {
          current = 3.5 + math.sin(t * 0.6) * 0.4;
          pf = 0.71;
          phaseAngle = -15.0;
          thdCurrent = 24.5;
        } else {
          current = 5.0 + math.sin(t * 0.3) * 0.6;
          pf = 0.96;
          phaseAngle = -16.0;
          thdCurrent = 4.1;
        }
        crestFactor = 1.42 + (thdCurrent / 50.0);
        harmonics = {
          "IR_H1": "${(current * 0.95).toStringAsFixed(3)}<0.0",
          "IR_H3": "${(current * (thdCurrent / 120.0)).toStringAsFixed(3)}<140.0",
          "IR_H5": "${(current * (thdCurrent / 180.0)).toStringAsFixed(3)}<-30.0",
          "IR_H7": "${(current * (thdCurrent / 260.0)).toStringAsFixed(3)}<60.0",
          "IR_H9": "0.02<0.0",
          "IR_H11": "0.01<0.0",
        };
        break;
    }

    final realPower = voltage * current * pf.abs(); // Watts
    final apparentPower = voltage * current; // VA
    final reactivePower = math.sqrt(math.max(0.0, (apparentPower * apparentPower) - (realPower * realPower))) * (phaseAngle < 0 ? 1 : -1);

    final payload = <String, dynamic>{
      "F": double.parse(freq.toStringAsFixed(2)),
      "R": double.parse(voltage.toStringAsFixed(1)),
      "IR": double.parse(current.toStringAsFixed(3)),
      "PR": double.parse(realPower.toStringAsFixed(1)),
      "QR": double.parse(reactivePower.toStringAsFixed(1)),
      "SR": double.parse(apparentPower.toStringAsFixed(1)),
      "PFR": double.parse(pf.toStringAsFixed(3)),
      "PHR": double.parse(phaseAngle.toStringAsFixed(1)),
      "CFR": double.parse(crestFactor.toStringAsFixed(2)),
      "THD_VR": double.parse(thdVoltage.toStringAsFixed(2)),
      "THD_IR": double.parse(thdCurrent.toStringAsFixed(2)),
    };

    payload.addAll(harmonics);
    return payload;
  }

  void dispose() {
    stopSimulation();
    _client?.disconnect();
    _telemetryController.close();
    _statusController.close();
    _rawJsonController.close();
  }
}

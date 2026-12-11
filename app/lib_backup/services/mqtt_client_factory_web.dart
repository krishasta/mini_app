import 'package:mqtt_client/mqtt_browser_client.dart';
import 'package:mqtt_client/mqtt_client.dart';

MqttClient createMqttClient(String broker, String clientId, int port, {bool useWebSocket = false}) {
  // Browsers require WebSocket URL e.g. ws://98.130.58.226:8083/mqtt or wss://
  final wsUrl = broker.startsWith('ws://') || broker.startsWith('wss://')
      ? broker
      : 'ws://$broker';
  final client = MqttBrowserClient.withPort(wsUrl, clientId, port);
  client.setProtocolV311();
  return client;
}

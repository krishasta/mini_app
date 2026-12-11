import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

MqttClient createMqttClient(String broker, String clientId, int port, {bool useWebSocket = false}) {
  final client = MqttServerClient.withPort(broker, clientId, port);
  client.useWebSocket = useWebSocket;
  return client;
}

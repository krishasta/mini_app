import 'package:mqtt_client/mqtt_client.dart';

MqttClient createMqttClient(String broker, String clientId, int port, {bool useWebSocket = false}) {
  throw UnsupportedError('Cannot create MQTT client on unknown platform');
}

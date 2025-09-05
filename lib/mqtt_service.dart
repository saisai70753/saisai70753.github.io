import 'dart:io';

import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

/// The MQTT client instance.
MqttServerClient client = MqttServerClient('broker.emqx.io', '8083');

/// Connects the MQTT client to the broker.
/// Returns true if the connection is successful, false otherwise.
Future<bool> connectClient() async {
  client.logging(on: false); // Set logging to false
  client.keepAlivePeriod = 60;
  client.onDisconnected = onDisconnected;
  client.onConnected = onConnected;
  client.pongCallback = pong;

  final connMess = MqttConnectMessage()
      .withClientIdentifier('dart_client')
      .withWillTopic('willtopic')
      .withWillMessage('My Will message')
      .startClean()
      .withWillQos(MqttQos.atLeastOnce);

  client.connectionMessage = connMess;

  try {
    await client.connect();
  } on NoConnectionException catch (e) {
    print('Client exception - $e');
    client.disconnect();
    return false;
  } on SocketException catch (e) {
    print('Socket exception - $e');
    client.disconnect();
    return false;
  }

  if (client.connectionStatus!.state == MqttConnectionState.connected) {
    return true;
  } else {
    client.disconnect();
    return false;
  }
}

/// Publishes a message to a given topic.
void publish(String topic, String message) {
  final builder = MqttClientPayloadBuilder();
  builder.addString(message);

  client.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
}

/// The unsolicited disconnect callback.
void onDisconnected() {
  print('OnDisconnected client callback - Client disconnection');
  if (client.connectionStatus!.disconnectionOrigin ==
      MqttDisconnectionOrigin.solicited) {
    print('OnDisconnected callback is solicited, this is correct');
  }
}

/// The successful connect callback.
void onConnected() {
  print('OnConnected client callback - Client connection was sucessful');
}

/// Pong callback.
void pong() {
  print('Ping response client callback invoked');
}

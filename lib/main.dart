import 'package:flutter/material.dart';

import 'dart:async';

import 'package:mqtt_github_app/mqtt_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter MQTT Demo',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const MqttClientPage(),
    );
  }
}

class MqttClientPage extends StatefulWidget {
  const MqttClientPage({super.key});

  @override
  State<MqttClientPage> createState() => _MqttClientPageState();
}

class _MqttClientPageState extends State<MqttClientPage> {
  final TextEditingController _messageController = TextEditingController();
  bool _isConnected = false;
  String _statusText = 'Connecting...';

  @override
  void initState() {
    super.initState();
    _connectToBroker();
  }

  Future<void> _connectToBroker() async {
    bool connected = await connectClient();
    if (mounted) {
      setState(() {
        _isConnected = connected;
        _statusText = connected ? 'Connected to broker.' : 'Connection failed.';
      });
    }
  }

  void _sendMessage() {
    if (_isConnected) {
      final message = _messageController.text;
      if (message.isNotEmpty) {
        publish('flutter_test/', message);
        _messageController.clear();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Message sent!')));
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not connected to the broker.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MQTT Publisher')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text(
              _statusText,
              style: TextStyle(
                color: _isConnected ? Colors.green : Colors.red,
                fontSize: 16.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _messageController,
              decoration: const InputDecoration(
                labelText: 'Enter a message',
                border: OutlineInputBorder(),
              ),
              enabled: _isConnected,
            ),
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed: _isConnected ? _sendMessage : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _isConnected ? Colors.blue : Colors.grey,
              ),
              child: const Text('Publish Message'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }
}

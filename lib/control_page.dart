import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math';
import 'dart:convert'; // Import this to use JSON encoding
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_browser_client.dart';
import 'package:uuid/uuid.dart';

import 'greenhouse_model.dart';
import 'package:intl/intl.dart';

class ControlPage extends StatefulWidget {
  const ControlPage({super.key});

  @override
  State<ControlPage> createState() => _ControlPageState();
}

class _ControlPageState extends State<ControlPage> {
  // Sample data to simulate real-time updates
  GreenhouseData _sensorData = GreenhouseData(
    temperature: 25.0,
    humidity: 60.0,
    soilMoisture: 'Wet',
    pumpStatus: 'OFF',
    fanInStatus: 'OFF',
    fanOutStatus: 'OFF',
    phase: 'incubation',
    controlMode: 'auto',
  );

  // States for the control panel
  late String _currentPhase;
  late String _currentControlMode;
  late bool _pumpToggle;
  late bool _fanInToggle;
  late bool _fanOutToggle;
  late DateTime _lastUpdatedTime;

  // MQTT Client
  late MqttBrowserClient _mqttClient;

  Timer? _timer;
  Timer? _hybridTimer;
  Duration _hybridCountdown = const Duration(hours: 1);
  final Random _random = Random();
  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    _currentPhase = _sensorData.phase!;
    _currentControlMode = _sensorData.controlMode!;
    _pumpToggle = _sensorData.pumpStatus == 'ON';
    _fanInToggle = _sensorData.fanInStatus == 'ON';
    _fanOutToggle = _sensorData.fanOutStatus == 'ON';
    _lastUpdatedTime = DateTime.now();

    _setupMqttClient();
    _connectMqtt();
    // The timer is now started inside the onConnected callback
  }

  void _setupMqttClient() {
    // New broker URL and secure port for a more reliable connection
    _mqttClient = MqttBrowserClient('wss://test.mosquitto.org', _uuid.v4());
    _mqttClient.logging(on: true);
    // Explicitly set the secure port to 8883 for web sockets.
    _mqttClient.port = 8883;
    _mqttClient.keepAlivePeriod = 20;
    _mqttClient.onDisconnected = () => print('MQTT Disconnected');
    _mqttClient.onConnected = () {
      print('MQTT Connected');
      // Now that we're connected, start the timer
      _startContinuousPublishing();
    };
  }

  void _connectMqtt() async {
    try {
      await _mqttClient.connect();
    } catch (e) {
      print('MQTT connection failed: $e');
      _mqttClient.disconnect();
    }
  }

  void _publishTemperature() {
    if (_mqttClient.connectionStatus?.state == MqttConnectionState.connected) {
      final topic = 'Temperature';
      final int tempValue = _random.nextInt(11); // randrange(0, 10) in Python
      final builder = MqttClientPayloadBuilder();
      builder.addString(tempValue.toString());
      _mqttClient.publishMessage(topic, MqttQos.atMostOnce, builder.payload!);

      print('Published $tempValue to topic $topic');
    } else {
      print('Not connected to MQTT broker, cannot publish.');
    }
  }

  void _startContinuousPublishing() {
    // The timer now runs every second, just like your Python code.
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _publishTemperature();
    });
  }

  // The rest of the code is unchanged for now, but will not affect the publishing
  // as the _publishControlStatus() calls have been removed from _updateSettings().

  void _startHybridTimer() {
    _hybridTimer?.cancel();
    _hybridCountdown = const Duration(hours: 1);
    _hybridTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_hybridCountdown.inSeconds <= 0) {
        setState(() {
          _currentControlMode = 'auto';
        });
        _hybridTimer?.cancel();
      } else {
        setState(() {
          _hybridCountdown -= const Duration(seconds: 1);
        });
      }
    });
  }

  void _updateSettings(Map<String, dynamic> updates) {
    setState(() {
      if (updates.containsKey('control_mode')) {
        _currentControlMode = updates['control_mode'];
      }
      if (updates.containsKey('current_phase')) {
        _currentPhase = updates['current_phase'];
      }
      if (updates.containsKey('manual_control_state.pump')) {
        _pumpToggle = updates['manual_control_state.pump'] == 'ON';
      }
      if (updates.containsKey('manual_control_state.fan_in')) {
        _fanInToggle = updates['manual_control_state.fan_in'] == 'ON';
      }
      if (updates.containsKey('manual_control_state.fan_out')) {
        _fanOutToggle = updates['manual_control_state.fan_out'] == 'ON';
      }

      // Reset hybrid timer on any manual change
      if (_currentControlMode == 'hybrid' &&
          (updates.containsKey('manual_control_state.pump') ||
              updates.containsKey('manual_control_state.fan_in') ||
              updates.containsKey('manual_control_state.fan_out'))) {
        _startHybridTimer();
      }
    });
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$hours:$minutes:$seconds';
  }

  @override
  void dispose() {
    _timer?.cancel();
    _hybridTimer?.cancel();
    _mqttClient.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  const SizedBox(height: 24),
                  _buildSensorReadings(),
                  const SizedBox(height: 24),
                  _buildControlPanel(),
                  const SizedBox(height: 24),
                  _buildActuatorStatus(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Text(
          'Greenhouse Control Panel',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Monitor and manage your greenhouse in real-time.',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Colors.grey[500]),
        ),
      ],
    );
  }

  Widget _buildSensorReadings() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(24.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildReadingCard(
                  '🌡️',
                  'Temperature',
                  '${_sensorData.temperature?.toStringAsFixed(1) ?? '--'}°C',
                ),
                _buildReadingCard(
                  '💧',
                  'Humidity',
                  '${_sensorData.humidity?.toStringAsFixed(1) ?? '--'}%',
                ),
                _buildReadingCard(
                  '🌱',
                  'Soil Moisture',
                  _sensorData.soilMoisture ?? '--',
                ),
              ],
            ),
          ),
          Text(
            'Growing Phase: ${_currentPhase[0].toUpperCase() + _currentPhase.substring(1)}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.green,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Last Read: ${DateFormat('h:mm:ss a, MMMM d, y').format(_lastUpdatedTime)}',
            style: TextStyle(color: Colors.grey[500], fontSize: 10),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildReadingCard(String emoji, String title, String value) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 4),
        Text(title, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
        Text(
          value,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildControlPanel() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Control Panel',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildControlSection(),
            const SizedBox(height: 16),
            if (_currentControlMode == 'manual' ||
                _currentControlMode == 'hybrid')
              _buildManualControls(),
          ],
        ),
      ),
    );
  }

  Widget _buildControlSection() {
    return Column(
      children: [
        // Growing Phase Dropdown
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Growing Phase',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _currentPhase,
              items: ['incubation', 'blooming'].map((String phase) {
                return DropdownMenuItem<String>(
                  value: phase,
                  child: Text(phase[0].toUpperCase() + phase.substring(1)),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  _updateSettings({'current_phase': newValue});
                }
              },
              decoration: const InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
                contentPadding: EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        // Control Mode Radio Buttons
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Control Mode',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            RadioListTile<String>(
              title: const Text('Auto'),
              value: 'auto',
              groupValue: _currentControlMode,
              onChanged: (String? value) {
                _updateSettings({'control_mode': value});
              },
              contentPadding: EdgeInsets.zero,
            ),
            RadioListTile<String>(
              title: const Text('Manual'),
              value: 'manual',
              groupValue: _currentControlMode,
              onChanged: (String? value) {
                _updateSettings({'control_mode': value});
              },
              contentPadding: EdgeInsets.zero,
            ),
            RadioListTile<String>(
              value: 'hybrid',
              groupValue: _currentControlMode,
              onChanged: (String? value) {
                _updateSettings({'control_mode': value});
              },
              contentPadding: EdgeInsets.zero,
              title: Row(
                children: [
                  const Text('Hybrid'),
                  const Spacer(),
                  if (_currentControlMode == 'hybrid')
                    Text(
                      _formatDuration(_hybridCountdown),
                      style: TextStyle(
                        color: _hybridCountdown.inMinutes < 5
                            ? Colors.red
                            : Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildManualControls() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildManualControlToggle('Pump', _pumpToggle, (value) {
            _updateSettings({
              'manual_control_state.pump': value ? 'ON' : 'OFF',
            });
          }),
          _buildManualControlToggle('Fan IN', _fanInToggle, (value) {
            _updateSettings({
              'manual_control_state.fan_in': value ? 'ON' : 'OFF',
            });
          }),
          _buildManualControlToggle('Fan OUT', _fanOutToggle, (value) {
            _updateSettings({
              'manual_control_state.fan_out': value ? 'ON' : 'OFF',
            });
          }),
        ],
      ),
    );
  }

  Widget _buildManualControlToggle(
    String label,
    bool value,
    Function(bool) onChanged,
  ) {
    return Column(
      children: [
        Text(label),
        Switch(value: value, onChanged: onChanged, activeColor: Colors.green),
      ],
    );
  }

  Widget _buildActuatorStatus() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Actuator Status (Real-time)',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildStatusIndicators(),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusIndicators() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatusIndicator('Pump', _sensorData.pumpStatus ?? '--'),
        _buildStatusIndicator('Fan IN', _sensorData.fanInStatus ?? '--'),
        _buildStatusIndicator('Fan OUT', _sensorData.fanOutStatus ?? '--'),
      ],
    );
  }

  Widget _buildStatusIndicator(String label, String status) {
    final bool isOn = status == 'ON';
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isOn ? Colors.green : Colors.grey,
          ),
        ),
        const SizedBox(width: 8),
        Text('$label:', style: const TextStyle(fontWeight: FontWeight.w500)),
        const SizedBox(width: 4),
        Text(
          status,
          style: TextStyle(color: isOn ? Colors.green : Colors.grey),
        ),
      ],
    );
  }
}

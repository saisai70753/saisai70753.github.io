// A Dart model class for representing the greenhouse data.
// This model corresponds to the JSON structure of the data sent to Firestore.

class GreenhouseData {
  final String? timestamp;
  final String? controlMode;
  final double? temperature;
  final double? humidity;
  final String? soilMoisture;
  final String? pumpStatus;
  final String? fanInStatus;
  final String? fanOutStatus;
  final String? phase;

  GreenhouseData({
    this.timestamp,
    this.controlMode,
    this.temperature,
    this.humidity,
    this.soilMoisture,
    this.pumpStatus,
    this.fanInStatus,
    this.fanOutStatus,
    this.phase,
  });

  // Factory constructor to create a GreenhouseData instance from a JSON map.
  factory GreenhouseData.fromJson(Map<String, dynamic> json) {
    return GreenhouseData(
      timestamp: json['timestamp'],
      controlMode: json['control_mode'],
      temperature: json['temperature'] is int
          ? (json['temperature'] as int).toDouble()
          : json['temperature'],
      humidity: json['humidity'] is int
          ? (json['humidity'] as int).toDouble()
          : json['humidity'],
      soilMoisture: json['soil_moisture'],
      pumpStatus: json['pump_status'],
      fanInStatus: json['fan_in_status'],
      fanOutStatus: json['fan_out_status'],
      phase: json['phase'],
    );
  }

  // Method to convert a GreenhouseData instance to a JSON map.
  Map<String, dynamic> toJson() {
    return {
      'timestamp': timestamp,
      'control_mode': controlMode,
      'temperature': temperature,
      'humidity': humidity,
      'soil_moisture': soilMoisture,
      'pump_status': pumpStatus,
      'fan_in_status': fanInStatus,
      'fan_out_status': fanOutStatus,
      'phase': phase,
    };
  }
}

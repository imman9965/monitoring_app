import 'package:equatable/equatable.dart';

class LiveLocationModel extends Equatable {
  final int employeeId;
  final String name;
  final String email;
  final double latitude;
  final double longitude;
  final double? accuracy;
  final double? speed;
  final double? heading;
  final DateTime updatedAt;

  const LiveLocationModel({
    required this.employeeId,
    required this.name,
    required this.email,
    required this.latitude,
    required this.longitude,
    this.accuracy,
    this.speed,
    this.heading,
    required this.updatedAt,
  });

  factory LiveLocationModel.fromJson(Map<String, dynamic> json) {
    double? toDouble(dynamic v) =>
        v == null ? null : (v is num ? v.toDouble() : double.tryParse(v.toString()));

    return LiveLocationModel(
      employeeId: json['employee_id'] as int,
      name: json['name'] ?? json['employeeName'] ?? '',
      email: json['email'] ?? '',
      latitude: toDouble(json['latitude'])!,
      longitude: toDouble(json['longitude'])!,
      accuracy: toDouble(json['accuracy']),
      speed: toDouble(json['speed']),
      heading: toDouble(json['heading']),
      updatedAt: DateTime.parse(
        (json['updated_at'] ?? json['timestamp'] ?? DateTime.now().toIso8601String()).toString(),
      ),
    );
  }

  LiveLocationModel copyWith({
    double? latitude,
    double? longitude,
    double? accuracy,
    DateTime? updatedAt,
  }) {
    return LiveLocationModel(
      employeeId: employeeId,
      name: name,
      email: email,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      accuracy: accuracy ?? this.accuracy,
      speed: speed,
      heading: heading,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [employeeId, latitude, longitude, updatedAt];
}

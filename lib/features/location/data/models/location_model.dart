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

    // Accept both snake_case (REST + admin location_update event) and
    // camelCase (employee `location:broadcast` socket event).
    final rawId = json['employee_id'] ?? json['employeeId'];
    return LiveLocationModel(
      employeeId: rawId is int ? rawId : int.parse(rawId.toString()),
      name: json['name'] ?? json['employeeName'] ?? '',
      email: json['email'] ?? '',
      latitude: toDouble(json['latitude'])!,
      longitude: toDouble(json['longitude'])!,
      accuracy: toDouble(json['accuracy']),
      speed: toDouble(json['speed']),
      heading: toDouble(json['heading']),
      updatedAt: DateTime.parse(
        (json['updated_at'] ?? json['updatedAt'] ?? json['timestamp'] ?? DateTime.now().toIso8601String()).toString(),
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

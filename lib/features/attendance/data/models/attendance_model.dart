import 'package:equatable/equatable.dart';

class AttendanceModel extends Equatable {
  final int id;
  final int employeeId;
  final String? employeeName;
  final DateTime checkIn;
  final DateTime? checkOut;
  final double? checkInLat;
  final double? checkInLng;
  final double? checkOutLat;
  final double? checkOutLng;
  final String status;

  const AttendanceModel({
    required this.id,
    required this.employeeId,
    this.employeeName,
    required this.checkIn,
    this.checkOut,
    this.checkInLat,
    this.checkInLng,
    this.checkOutLat,
    this.checkOutLng,
    this.status = 'present',
  });

  bool get isCheckedIn => checkOut == null;

  Duration? get duration => checkOut?.difference(checkIn);

  factory AttendanceModel.fromJson(Map<String, dynamic> json) {
    double? toDouble(dynamic v) =>
        v == null ? null : (v is num ? v.toDouble() : double.tryParse(v.toString()));

    return AttendanceModel(
      id: json['id'] as int,
      employeeId: json['employee_id'] as int,
      employeeName: json['employee_name'] as String?,
      checkIn: DateTime.parse(json['check_in'].toString()),
      checkOut: json['check_out'] != null ? DateTime.parse(json['check_out'].toString()) : null,
      checkInLat: toDouble(json['check_in_lat']),
      checkInLng: toDouble(json['check_in_lng']),
      checkOutLat: toDouble(json['check_out_lat']),
      checkOutLng: toDouble(json['check_out_lng']),
      status: json['status'] ?? 'present',
    );
  }

  @override
  List<Object?> get props => [id, employeeId, checkIn, checkOut, status];
}

class GeofenceModel extends Equatable {
  final int id;
  final String name;
  final double latitude;
  final double longitude;
  final double radius;
  final bool isActive;

  const GeofenceModel({
    required this.id,
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radius,
    required this.isActive,
  });

  factory GeofenceModel.fromJson(Map<String, dynamic> json) {
    double toDouble(dynamic v) => v is num ? v.toDouble() : double.parse(v.toString());
    return GeofenceModel(
      id: json['id'] as int,
      name: json['name'] ?? 'Office',
      latitude: toDouble(json['latitude']),
      longitude: toDouble(json['longitude']),
      radius: toDouble(json['radius']),
      isActive: json['is_active'] ?? false,
    );
  }

  @override
  List<Object?> get props => [id, latitude, longitude, radius];
}

import 'package:dio/dio.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_client.dart';
import '../models/attendance_model.dart';

class GeofenceViolationException implements Exception {
  final String message;
  final int? distance;
  GeofenceViolationException(this.message, {this.distance});
}

abstract class AttendanceRemoteDataSource {
  Future<AttendanceModel> checkIn(double lat, double lng);
  Future<AttendanceModel> checkOut(double lat, double lng);
  Future<({bool isCheckedIn, AttendanceModel? attendance})> getCurrentStatus();
  Future<List<AttendanceModel>> getMyAttendance({DateTime? from, DateTime? to});
  Future<GeofenceModel?> getActiveGeofence();
}

class AttendanceRemoteDataSourceImpl implements AttendanceRemoteDataSource {
  final ApiClient _client;
  AttendanceRemoteDataSourceImpl(this._client);

  @override
  Future<AttendanceModel> checkIn(double lat, double lng) async {
    try {
      final res = await _client.dio.post(
        ApiPaths.checkIn,
        data: {'latitude': lat, 'longitude': lng},
      );
      return AttendanceModel.fromJson(res.data['data']);
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        throw GeofenceViolationException(
          e.response?.data?['message'] ?? 'Outside geofence',
          distance: e.response?.data?['data']?['distance'],
        );
      }
      throw Exception(e.response?.data?['message'] ?? 'Check-in failed');
    }
  }

  @override
  Future<AttendanceModel> checkOut(double lat, double lng) async {
    try {
      final res = await _client.dio.post(
        ApiPaths.checkOut,
        data: {'latitude': lat, 'longitude': lng},
      );
      return AttendanceModel.fromJson(res.data['data']);
    } on DioException catch (e) {
      if (e.response?.statusCode == 403) {
        throw GeofenceViolationException(
          e.response?.data?['message'] ?? 'Outside geofence',
        );
      }
      throw Exception(e.response?.data?['message'] ?? 'Check-out failed');
    }
  }

  @override
  Future<({bool isCheckedIn, AttendanceModel? attendance})> getCurrentStatus() async {
    final res = await _client.dio.get(ApiPaths.currentStatus);
    final data = res.data['data'];
    return (
      isCheckedIn: data['isCheckedIn'] as bool,
      attendance: data['attendance'] != null
          ? AttendanceModel.fromJson(data['attendance'])
          : null,
    );
  }

  @override
  Future<List<AttendanceModel>> getMyAttendance({DateTime? from, DateTime? to}) async {
    final res = await _client.dio.get(
      ApiPaths.myAttendance,
      queryParameters: {
        if (from != null) 'startDate': from.toIso8601String(),
        if (to != null) 'endDate': to.toIso8601String(),
      },
    );
    return (res.data['data'] as List)
        .map((e) => AttendanceModel.fromJson(e))
        .toList();
  }

  @override
  Future<GeofenceModel?> getActiveGeofence() async {
    final res = await _client.dio.get(ApiPaths.activeGeofence);
    if (res.data['data'] == null) return null;
    return GeofenceModel.fromJson(res.data['data']);
  }
}

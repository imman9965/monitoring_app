import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../attendance/data/models/attendance_model.dart';

class DashboardStats {
  final int totalEmployees;
  final int currentlyCheckedIn;
  final int todayAttendance;
  final int weekAttendance;

  DashboardStats({
    required this.totalEmployees,
    required this.currentlyCheckedIn,
    required this.todayAttendance,
    required this.weekAttendance,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
        totalEmployees: json['totalEmployees'] ?? 0,
        currentlyCheckedIn: json['currentlyCheckedIn'] ?? 0,
        todayAttendance: json['todayAttendance'] ?? 0,
        weekAttendance: json['weekAttendance'] ?? 0,
      );
}

abstract class AdminRemoteDataSource {
  Future<DashboardStats> getDashboard();
  Future<List<UserModel>> getEmployees();
  Future<List<AttendanceModel>> getAllAttendance({
    int? employeeId,
    DateTime? from,
    DateTime? to,
    String? status,
  });
  Future<GeofenceModel> setGeofence({
    required String name,
    required double latitude,
    required double longitude,
    required double radius,
  });
}

class AdminRemoteDataSourceImpl implements AdminRemoteDataSource {
  final ApiClient _client;
  AdminRemoteDataSourceImpl(this._client);

  @override
  Future<DashboardStats> getDashboard() async {
    final res = await _client.dio.get(ApiPaths.dashboard);
    return DashboardStats.fromJson(res.data['data']);
  }

  @override
  Future<List<UserModel>> getEmployees() async {
    final res = await _client.dio.get(ApiPaths.employees);
    return (res.data['data'] as List).map((e) => UserModel.fromJson(e)).toList();
  }

  @override
  Future<List<AttendanceModel>> getAllAttendance({
    int? employeeId,
    DateTime? from,
    DateTime? to,
    String? status,
  }) async {
    final res = await _client.dio.get(
      ApiPaths.allAttendance,
      queryParameters: {
        if (employeeId != null) 'employeeId': employeeId,
        if (from != null) 'startDate': from.toIso8601String(),
        if (to != null) 'endDate': to.toIso8601String(),
        if (status != null) 'status': status,
      },
    );
    return (res.data['data'] as List)
        .map((e) => AttendanceModel.fromJson(e))
        .toList();
  }

  @override
  Future<GeofenceModel> setGeofence({
    required String name,
    required double latitude,
    required double longitude,
    required double radius,
  }) async {
    final res = await _client.dio.post(ApiPaths.geofences, data: {
      'name': name,
      'latitude': latitude,
      'longitude': longitude,
      'radius': radius,
    });
    return GeofenceModel.fromJson(res.data['data']);
  }
}

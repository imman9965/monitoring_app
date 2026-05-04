import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../../../attendance/data/models/attendance_model.dart';
import '../../../auth/data/models/user_model.dart';
import '../datasources/admin_remote_datasource.dart';

abstract class AdminRepository {
  Future<Either<Failure, DashboardStats>> getDashboard();
  Future<Either<Failure, List<UserModel>>> getEmployees();
  Future<Either<Failure, List<AttendanceModel>>> getAllAttendance({
    int? employeeId,
    DateTime? from,
    DateTime? to,
    String? status,
  });
  Future<Either<Failure, GeofenceModel>> setGeofence({
    required String name,
    required double latitude,
    required double longitude,
    required double radius,
  });
}

class AdminRepositoryImpl implements AdminRepository {
  final AdminRemoteDataSource _remote;
  AdminRepositoryImpl(this._remote);

  @override
  Future<Either<Failure, DashboardStats>> getDashboard() async {
    try {
      return Right(await _remote.getDashboard());
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<UserModel>>> getEmployees() async {
    try {
      return Right(await _remote.getEmployees());
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<AttendanceModel>>> getAllAttendance({
    int? employeeId,
    DateTime? from,
    DateTime? to,
    String? status,
  }) async {
    try {
      return Right(await _remote.getAllAttendance(
        employeeId: employeeId,
        from: from,
        to: to,
        status: status,
      ));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, GeofenceModel>> setGeofence({
    required String name,
    required double latitude,
    required double longitude,
    required double radius,
  }) async {
    try {
      return Right(await _remote.setGeofence(
        name: name,
        latitude: latitude,
        longitude: longitude,
        radius: radius,
      ));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}

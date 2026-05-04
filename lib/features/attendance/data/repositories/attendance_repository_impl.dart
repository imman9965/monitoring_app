import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../datasources/attendance_remote_datasource.dart';
import '../models/attendance_model.dart';

abstract class AttendanceRepository {
  Future<Either<Failure, AttendanceModel>> checkIn(double lat, double lng);
  Future<Either<Failure, AttendanceModel>> checkOut(double lat, double lng);
  Future<Either<Failure, ({bool isCheckedIn, AttendanceModel? attendance})>> getCurrentStatus();
  Future<Either<Failure, List<AttendanceModel>>> getMyAttendance({DateTime? from, DateTime? to});
  Future<Either<Failure, GeofenceModel?>> getActiveGeofence();
}

class AttendanceRepositoryImpl implements AttendanceRepository {
  final AttendanceRemoteDataSource _remote;
  AttendanceRepositoryImpl(this._remote);

  @override
  Future<Either<Failure, AttendanceModel>> checkIn(double lat, double lng) async {
    try {
      return Right(await _remote.checkIn(lat, lng));
    } on GeofenceViolationException catch (e) {
      return Left(GeofenceFailure(e.message, distance: e.distance));
    } catch (e) {
      return Left(ServerFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Either<Failure, AttendanceModel>> checkOut(double lat, double lng) async {
    try {
      return Right(await _remote.checkOut(lat, lng));
    } on GeofenceViolationException catch (e) {
      return Left(GeofenceFailure(e.message, distance: e.distance));
    } catch (e) {
      return Left(ServerFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Either<Failure, ({bool isCheckedIn, AttendanceModel? attendance})>> getCurrentStatus() async {
    try {
      return Right(await _remote.getCurrentStatus());
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<AttendanceModel>>> getMyAttendance({DateTime? from, DateTime? to}) async {
    try {
      return Right(await _remote.getMyAttendance(from: from, to: to));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, GeofenceModel?>> getActiveGeofence() async {
    try {
      return Right(await _remote.getActiveGeofence());
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}

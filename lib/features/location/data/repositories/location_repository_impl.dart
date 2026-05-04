import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../datasources/location_remote_datasource.dart';
import '../models/location_model.dart';

abstract class LocationRepository {
  Future<Either<Failure, void>> updateLocation({
    required double lat,
    required double lng,
    double? accuracy,
    double? speed,
    double? heading,
  });
  Future<Either<Failure, List<LiveLocationModel>>> getLiveLocations();
}

class LocationRepositoryImpl implements LocationRepository {
  final LocationRemoteDataSource _remote;
  LocationRepositoryImpl(this._remote);

  @override
  Future<Either<Failure, void>> updateLocation({
    required double lat,
    required double lng,
    double? accuracy,
    double? speed,
    double? heading,
  }) async {
    try {
      await _remote.updateLocation(
        lat: lat,
        lng: lng,
        accuracy: accuracy,
        speed: speed,
        heading: heading,
      );
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<LiveLocationModel>>> getLiveLocations() async {
    try {
      return Right(await _remote.getLiveLocations());
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}

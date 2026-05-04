import 'package:equatable/equatable.dart';

abstract class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object> get props => [message];
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No internet connection']);
}

class AuthFailure extends Failure {
  const AuthFailure(super.message);
}

class LocationFailure extends Failure {
  const LocationFailure(super.message);
}

class GeofenceFailure extends Failure {
  final int? distance;
  const GeofenceFailure(super.message, {this.distance});

  @override
  List<Object> get props => [message, distance ?? 0];
}

class CacheFailure extends Failure {
  const CacheFailure(super.message);
}

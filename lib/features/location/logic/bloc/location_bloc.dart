import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/network/socket_service.dart';
import '../../../../core/utils/location_service.dart';
import '../../data/models/location_model.dart';
import '../../data/repositories/location_repository_impl.dart';

abstract class LocationEvent extends Equatable {
  const LocationEvent();
  @override
  List<Object?> get props => [];
}

class StartLiveTracking extends LocationEvent {}
class StopLiveTracking extends LocationEvent {}
class LoadLiveLocations extends LocationEvent {}
class _LocationsUpdated extends LocationEvent {
  final LiveLocationModel location;
  const _LocationsUpdated(this.location);
  @override
  List<Object?> get props => [location];
}

abstract class LocationState extends Equatable {
  const LocationState();
  @override
  List<Object?> get props => [];
}

class LocationInitial extends LocationState {}
class LocationLoading extends LocationState {}
class LiveLocationsLoaded extends LocationState {
  final Map<int, LiveLocationModel> locations;
  const LiveLocationsLoaded(this.locations);
  @override
  List<Object?> get props => [locations];
}
class LocationError extends LocationState {
  final String message;
  const LocationError(this.message);
  @override
  List<Object?> get props => [message];
}

class LocationBloc extends Bloc<LocationEvent, LocationState> {
  final LocationRepository _repository;
  final SocketService _socket;

  void Function()? _unsubLocationUpdate;
  Timer? _refreshTimer;

  LocationBloc(this._repository, this._socket) : super(LocationInitial()) {
    on<LoadLiveLocations>(_onLoadLive);
    on<StartLiveTracking>(_onStart);
    on<StopLiveTracking>(_onStop);
    on<_LocationsUpdated>(_onUpdated);
  }

  Future<void> _onLoadLive(LoadLiveLocations e, Emitter<LocationState> emit) async {
    emit(LocationLoading());
    final result = await _repository.getLiveLocations();
    result.fold(
      (f) => emit(LocationError(f.message)),
      (list) {
        final map = {for (var l in list) l.employeeId: l};
        emit(LiveLocationsLoaded(map));
      },
    );
  }

  Future<void> _onStart(StartLiveTracking e, Emitter<LocationState> emit) async {
    await _socket.connect();
    _unsubLocationUpdate?.call();
    _unsubLocationUpdate = _socket.subscribe('location_update', (data) {
      try {
        final loc = LiveLocationModel.fromJson(Map<String, dynamic>.from(data));
        add(_LocationsUpdated(loc));
      } catch (_) {}
    });

    // Refresh full list periodically as fallback
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      add(LoadLiveLocations());
    });
    add(LoadLiveLocations());
  }

  Future<void> _onStop(StopLiveTracking e, Emitter<LocationState> emit) async {
    _unsubLocationUpdate?.call();
    _unsubLocationUpdate = null;
    _refreshTimer?.cancel();
    _refreshTimer = null;
    // Don't disconnect the socket — chat features may still be using it.
  }

  void _onUpdated(_LocationsUpdated e, Emitter<LocationState> emit) {
    if (state is LiveLocationsLoaded) {
      final current = (state as LiveLocationsLoaded).locations;
      final updated = Map<int, LiveLocationModel>.from(current);
      updated[e.location.employeeId] = e.location;
      emit(LiveLocationsLoaded(updated));
    } else {
      emit(LiveLocationsLoaded({e.location.employeeId: e.location}));
    }
  }

  @override
  Future<void> close() {
    _unsubLocationUpdate?.call();
    _refreshTimer?.cancel();
    return super.close();
  }
}

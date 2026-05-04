import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/location_service.dart';
import '../../data/models/attendance_model.dart';
import '../../data/repositories/attendance_repository_impl.dart';

// Events
abstract class AttendanceEvent extends Equatable {
  const AttendanceEvent();
  @override
  List<Object?> get props => [];
}

class LoadStatusRequested extends AttendanceEvent {}

class CheckInRequested extends AttendanceEvent {}

class CheckOutRequested extends AttendanceEvent {}

class LoadHistoryRequested extends AttendanceEvent {
  final DateTime? from;
  final DateTime? to;
  const LoadHistoryRequested({this.from, this.to});
  @override
  List<Object?> get props => [from, to];
}

// States
abstract class AttendanceState extends Equatable {
  const AttendanceState();
  @override
  List<Object?> get props => [];
}

class AttendanceInitial extends AttendanceState {}

class AttendanceLoading extends AttendanceState {}

class AttendanceProcessing extends AttendanceState {}

class AttendanceStatusLoaded extends AttendanceState {
  final bool isCheckedIn;
  final AttendanceModel? current;
  final GeofenceModel? geofence;
  const AttendanceStatusLoaded({required this.isCheckedIn, this.current, this.geofence});
  @override
  List<Object?> get props => [isCheckedIn, current, geofence];
}

class AttendanceHistoryLoaded extends AttendanceState {
  final List<AttendanceModel> history;
  const AttendanceHistoryLoaded(this.history);
  @override
  List<Object?> get props => [history];
}

class AttendanceSuccess extends AttendanceState {
  final String message;
  final AttendanceModel attendance;
  const AttendanceSuccess(this.message, this.attendance);
  @override
  List<Object?> get props => [message, attendance];
}

class AttendanceFailure extends AttendanceState {
  final String message;
  final int? distance;
  const AttendanceFailure(this.message, {this.distance});
  @override
  List<Object?> get props => [message, distance];
}

// Bloc
class AttendanceBloc extends Bloc<AttendanceEvent, AttendanceState> {
  final AttendanceRepository _repository;
  final LocationService _location;

  AttendanceBloc(this._repository, this._location) : super(AttendanceInitial()) {
    on<LoadStatusRequested>(_onLoadStatus);
    on<CheckInRequested>(_onCheckIn);
    on<CheckOutRequested>(_onCheckOut);
    on<LoadHistoryRequested>(_onLoadHistory);
  }

  Future<void> _onLoadStatus(LoadStatusRequested e, Emitter<AttendanceState> emit) async {
    emit(AttendanceLoading());
    final statusResult = await _repository.getCurrentStatus();
    final fenceResult = await _repository.getActiveGeofence();

    statusResult.fold(
      (f) => emit(AttendanceFailure(f.message)),
      (s) => emit(AttendanceStatusLoaded(
        isCheckedIn: s.isCheckedIn,
        current: s.attendance,
        geofence: fenceResult.fold((_) => null, (g) => g),
      )),
    );
  }

  Future<void> _onCheckIn(CheckInRequested e, Emitter<AttendanceState> emit) async {
    emit(AttendanceProcessing());
    final hasPerm = await _location.ensurePermissions();
    if (!hasPerm) {
      emit(const AttendanceFailure('Location permission required. Please enable in settings.'));
      return;
    }

    try {
      final pos = await _location.getCurrentPosition();
      final result = await _repository.checkIn(pos.latitude, pos.longitude);
      result.fold(
        (f) => emit(AttendanceFailure(
          f.message,
          distance: f is GeofenceFailure ? f.distance : null,
        )),
        (att) => emit(AttendanceSuccess('Checked in successfully', att)),
      );
    } catch (err) {
      emit(AttendanceFailure('Could not get location: $err'));
    }
  }

  Future<void> _onCheckOut(CheckOutRequested e, Emitter<AttendanceState> emit) async {
    emit(AttendanceProcessing());
    final hasPerm = await _location.ensurePermissions();
    if (!hasPerm) {
      emit(const AttendanceFailure('Location permission required'));
      return;
    }

    try {
      final pos = await _location.getCurrentPosition();
      final result = await _repository.checkOut(pos.latitude, pos.longitude);
      result.fold(
        (f) => emit(AttendanceFailure(
          f.message,
          distance: f is GeofenceFailure ? f.distance : null,
        )),
        (att) => emit(AttendanceSuccess('Checked out successfully', att)),
      );
    } catch (err) {
      emit(AttendanceFailure('Could not get location: $err'));
    }
  }

  Future<void> _onLoadHistory(LoadHistoryRequested e, Emitter<AttendanceState> emit) async {
    emit(AttendanceLoading());
    final result = await _repository.getMyAttendance(from: e.from, to: e.to);
    result.fold(
      (f) => emit(AttendanceFailure(f.message)),
      (list) => emit(AttendanceHistoryLoaded(list)),
    );
  }
}

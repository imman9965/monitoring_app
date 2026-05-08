import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../attendance/data/models/attendance_model.dart';
import '../../../auth/data/models/user_model.dart';
import '../../data/datasources/admin_remote_datasource.dart';
import '../../data/repositories/admin_repository_impl.dart';

abstract class AdminEvent extends Equatable {
  const AdminEvent();
  @override
  List<Object?> get props => [];
}

class LoadDashboard extends AdminEvent {}

class LoadEmployees extends AdminEvent {}

class LoadAllAttendance extends AdminEvent {
  final int? employeeId;
  final DateTime? from;
  final DateTime? to;
  final String? status;
  const LoadAllAttendance({this.employeeId, this.from, this.to, this.status});
  @override
  List<Object?> get props => [employeeId, from, to, status];
}

class SetGeofence extends AdminEvent {
  final String name;
  final double latitude;
  final double longitude;
  final double radius;
  const SetGeofence({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radius,
  });
  @override
  List<Object?> get props => [name, latitude, longitude, radius];
}

abstract class AdminState extends Equatable {
  const AdminState();
  @override
  List<Object?> get props => [];
}

class AdminInitial extends AdminState {}

class AdminLoading extends AdminState {}

class DashboardLoaded extends AdminState {
  final DashboardStats stats;
  final List<UserModel> employees;
  const DashboardLoaded(this.stats, this.employees);
  @override
  List<Object?> get props => [stats, employees];
}

class EmployeesLoaded extends AdminState {
  final List<UserModel> employees;
  const EmployeesLoaded(this.employees);
  @override
  List<Object?> get props => [employees];
}

class AttendanceListLoaded extends AdminState {
  final List<AttendanceModel> attendance;
  const AttendanceListLoaded(this.attendance);
  @override
  List<Object?> get props => [attendance];
}

class GeofenceUpdated extends AdminState {
  final GeofenceModel geofence;
  const GeofenceUpdated(this.geofence);
  @override
  List<Object?> get props => [geofence];
}

class AdminError extends AdminState {
  final String message;
  const AdminError(this.message);
  @override
  List<Object?> get props => [message];
}

class AdminBloc extends Bloc<AdminEvent, AdminState> {
  final AdminRepository _repository;

  AdminBloc(this._repository) : super(AdminInitial()) {
    on<LoadDashboard>(_onLoadDashboard);
    on<LoadEmployees>(_onLoadEmployees);
    on<LoadAllAttendance>(_onLoadAttendance);
    on<SetGeofence>(_onSetGeofence);
  }

  Future<void> _onLoadDashboard(LoadDashboard e, Emitter<AdminState> emit) async {
    emit(AdminLoading());
    final stats = await _repository.getDashboard();
    final employees = await _repository.getEmployees();
    if (stats.isLeft() || employees.isLeft()) {
      final message = stats.fold((f) => f.message, (_) => null) ??
          employees.fold((f) => f.message, (_) => 'Failed to load dashboard');
      emit(AdminError(message!));
      return;
    }
    emit(DashboardLoaded(
      stats.getOrElse(() => DashboardStats(
            totalEmployees: 0,
            currentlyCheckedIn: 0,
            todayAttendance: 0,
            weekAttendance: 0,
          )),
      employees.getOrElse(() => []),
    ));
  }

  Future<void> _onLoadEmployees(LoadEmployees e, Emitter<AdminState> emit) async {
    emit(AdminLoading());
    final result = await _repository.getEmployees();
    result.fold(
      (f) => emit(AdminError(f.message)),
      (list) => emit(EmployeesLoaded(list)),
    );
  }

  Future<void> _onLoadAttendance(LoadAllAttendance e, Emitter<AdminState> emit) async {
    emit(AdminLoading());
    final result = await _repository.getAllAttendance(
      employeeId: e.employeeId,
      from: e.from,
      to: e.to,
      status: e.status,
    );
    result.fold(
      (f) => emit(AdminError(f.message)),
      (list) => emit(AttendanceListLoaded(list)),
    );
  }

  Future<void> _onSetGeofence(SetGeofence e, Emitter<AdminState> emit) async {
    emit(AdminLoading());
    final result = await _repository.setGeofence(
      name: e.name,
      latitude: e.latitude,
      longitude: e.longitude,
      radius: e.radius,
    );
    result.fold(
      (f) => emit(AdminError(f.message)),
      (g) => emit(GeofenceUpdated(g)),
    );
  }
}

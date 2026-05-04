import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/user_model.dart';
import '../../data/repositories/auth_repository_impl.dart';

// ===== Events =====
abstract class AuthEvent extends Equatable {
  const AuthEvent();
  @override
  List<Object?> get props => [];
}

class AuthCheckRequested extends AuthEvent {}

class AuthLoginRequested extends AuthEvent {
  final String email;
  final String password;
  const AuthLoginRequested(this.email, this.password);
  @override
  List<Object?> get props => [email, password];
}

class AuthLogoutRequested extends AuthEvent {}

class AuthOtpRequested extends AuthEvent {
  final String phone;
  const AuthOtpRequested(this.phone);
  @override
  List<Object?> get props => [phone];
}

class AuthOtpVerifyRequested extends AuthEvent {
  final String phone;
  final String code;
  final String? name;
  const AuthOtpVerifyRequested(this.phone, this.code, {this.name});
  @override
  List<Object?> get props => [phone, code, name];
}

class AuthOtpReset extends AuthEvent {}

// ===== States =====
abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthOtpSent extends AuthState {
  final String phone;
  final int expiresIn;
  final String? devCode;
  const AuthOtpSent({required this.phone, required this.expiresIn, this.devCode});
  @override
  List<Object?> get props => [phone, expiresIn, devCode];
}

class AuthAuthenticated extends AuthState {
  final UserModel user;
  const AuthAuthenticated(this.user);
  @override
  List<Object?> get props => [user];
}

class AuthUnauthenticated extends AuthState {}

class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
  @override
  List<Object?> get props => [message];
}

// ===== Bloc =====
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _repository;

  AuthBloc(this._repository) : super(AuthInitial()) {
    on<AuthCheckRequested>(_onCheck);
    on<AuthLoginRequested>(_onLogin);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthOtpRequested>(_onOtpRequest);
    on<AuthOtpVerifyRequested>(_onOtpVerify);
    on<AuthOtpReset>((_, emit) => emit(AuthInitial()));
  }

  Future<void> _onCheck(AuthCheckRequested e, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    final result = await _repository.getCurrentUser();
    result.fold(
      (l) => emit(AuthUnauthenticated()),
      (user) => emit(user == null ? AuthUnauthenticated() : AuthAuthenticated(user)),
    );
  }

  Future<void> _onLogin(AuthLoginRequested e, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    final result = await _repository.login(e.email, e.password);
    result.fold(
      (failure) => emit(AuthError(failure.message)),
      (user) => emit(AuthAuthenticated(user)),
    );
  }

  Future<void> _onLogout(AuthLogoutRequested e, Emitter<AuthState> emit) async {
    await _repository.logout();
    emit(AuthUnauthenticated());
  }

  Future<void> _onOtpRequest(AuthOtpRequested e, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    final result = await _repository.requestOtp(e.phone);
    result.fold(
      (f) => emit(AuthError(f.message)),
      (data) => emit(AuthOtpSent(
        phone: data.phone,
        expiresIn: data.expiresIn,
        devCode: data.devCode,
      )),
    );
  }

  Future<void> _onOtpVerify(AuthOtpVerifyRequested e, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    final result = await _repository.verifyOtp(e.phone, e.code, name: e.name);
    result.fold(
      (f) => emit(AuthError(f.message)),
      (user) => emit(AuthAuthenticated(user)),
    );
  }
}

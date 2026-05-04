import 'dart:convert';
import 'package:dartz/dartz.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/network/socket_service.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/user_model.dart';

abstract class AuthRepository {
  Future<Either<Failure, UserModel>> login(String email, String password);
  Future<Either<Failure, UserModel?>> getCurrentUser();
  Future<Either<Failure, ({String phone, int expiresIn, String? devCode})>> requestOtp(String phone);
  Future<Either<Failure, UserModel>> verifyOtp(String phone, String code, {String? name});
  Future<void> logout();
}

class AuthRepositoryImpl implements AuthRepository {
  final AuthRemoteDataSource _remote;
  final FlutterSecureStorage _storage;
  final SocketService _socket;

  AuthRepositoryImpl(this._remote, this._storage, this._socket);

  @override
  Future<Either<Failure, UserModel>> login(String email, String password) async {
    try {
      final result = await _remote.login(email, password);
      await _persist(result.user, result.token);
      return Right(result.user);
    } catch (e) {
      return Left(AuthFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Either<Failure, UserModel?>> getCurrentUser() async {
    try {
      final token = await _storage.read(key: AppConstants.tokenKey);
      if (token == null) return const Right(null);
      try {
        final user = await _remote.getMe();
        await _persist(user, token);
        return Right(user);
      } catch (_) {
        // Server unreachable — fall back to cached data so the app stays
        // usable offline, but stale role/profile data will be corrected on
        // the next successful launch.
        final userJson = await _storage.read(key: AppConstants.userKey);
        if (userJson != null) {
          return Right(UserModel.fromJson(jsonDecode(userJson)));
        }
        return const Left(AuthFailure('Session expired. Please log in again.'));
      }
    } catch (e) {
      return Left(AuthFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ({String phone, int expiresIn, String? devCode})>> requestOtp(String phone) async {
    try {
      return Right(await _remote.requestOtp(phone));
    } catch (e) {
      return Left(AuthFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }

  @override
  Future<Either<Failure, UserModel>> verifyOtp(String phone, String code, {String? name}) async {
    try {
      final result = await _remote.verifyOtp(phone, code, name: name);
      await _persist(result.user, result.token);
      return Right(result.user);
    } catch (e) {
      return Left(AuthFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _persist(UserModel user, String token) async {
    await _storage.write(key: AppConstants.tokenKey, value: token);
    await _storage.write(
      key: AppConstants.userKey,
      value: jsonEncode(user.toJson()),
    );
  }

  @override
  Future<void> logout() async {
    _socket.disconnect();
    await _storage.delete(key: AppConstants.tokenKey);
    await _storage.delete(key: AppConstants.userKey);
  }
}

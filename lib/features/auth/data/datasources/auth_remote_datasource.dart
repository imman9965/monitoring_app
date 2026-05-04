import 'package:dio/dio.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_client.dart';
import '../models/user_model.dart';

abstract class AuthRemoteDataSource {
  Future<({UserModel user, String token})> login(String email, String password);
  Future<UserModel> getMe();
  Future<({String phone, int expiresIn, String? devCode})> requestOtp(String phone);
  Future<({UserModel user, String token})> verifyOtp(String phone, String code, {String? name});
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final ApiClient _client;
  AuthRemoteDataSourceImpl(this._client);

  @override
  Future<({UserModel user, String token})> login(String email, String password) async {
    try {
      final response = await _client.dio.post(
        ApiPaths.login,
        data: {'email': email, 'password': password},
      );
      final data = response.data['data'];
      return (
        user: UserModel.fromJson(data['user']),
        token: data['token'] as String,
      );
    } on DioException catch (e) {
      throw Exception(e.response?.data?['message'] ?? 'Login failed');
    }
  }

  @override
  Future<UserModel> getMe() async {
    final response = await _client.dio.get(ApiPaths.me);
    return UserModel.fromJson(response.data['data']);
  }

  @override
  Future<({String phone, int expiresIn, String? devCode})> requestOtp(String phone) async {
    try {
      final res = await _client.dio.post(
        ApiPaths.otpRequest,
        data: {'phone': phone},
      );
      final data = res.data['data'];
      return (
        phone: data['phone'] as String,
        expiresIn: data['expiresIn'] as int,
        devCode: data['devCode'] as String?,
      );
    } on DioException catch (e) {
      throw Exception(e.response?.data?['message'] ?? 'Could not send OTP');
    }
  }

  @override
  Future<({UserModel user, String token})> verifyOtp(String phone, String code, {String? name}) async {
    try {
      final res = await _client.dio.post(
        ApiPaths.otpVerify,
        data: {'phone': phone, 'code': code, if (name != null) 'name': name},
      );
      final data = res.data['data'];
      return (
        user: UserModel.fromJson(data['user']),
        token: data['token'] as String,
      );
    } on DioException catch (e) {
      throw Exception(e.response?.data?['message'] ?? 'Invalid OTP');
    }
  }
}

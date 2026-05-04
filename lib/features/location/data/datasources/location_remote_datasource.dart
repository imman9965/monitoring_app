import '../../../../core/constants/app_constants.dart';
import '../../../../core/network/api_client.dart';
import '../models/location_model.dart';

abstract class LocationRemoteDataSource {
  Future<void> updateLocation({
    required double lat,
    required double lng,
    double? accuracy,
    double? speed,
    double? heading,
  });
  Future<List<LiveLocationModel>> getLiveLocations();
}

class LocationRemoteDataSourceImpl implements LocationRemoteDataSource {
  final ApiClient _client;
  LocationRemoteDataSourceImpl(this._client);

  @override
  Future<void> updateLocation({
    required double lat,
    required double lng,
    double? accuracy,
    double? speed,
    double? heading,
  }) async {
    await _client.dio.post(ApiPaths.updateLocation, data: {
      'latitude': lat,
      'longitude': lng,
      if (accuracy != null) 'accuracy': accuracy,
      if (speed != null) 'speed': speed,
      if (heading != null) 'heading': heading,
    });
  }

  @override
  Future<List<LiveLocationModel>> getLiveLocations() async {
    final res = await _client.dio.get(ApiPaths.liveLocations);
    return (res.data['data'] as List)
        .map((e) => LiveLocationModel.fromJson(e))
        .toList();
  }
}

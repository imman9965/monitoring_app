import 'dart:async';
import 'dart:ui';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart';

// Background isolate cannot access FlavorConfig — use compile-time constants here.
const _bgApiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://127.0.0.1:5000/api',
);

const _bgUpdateIntervalSeconds = 15;
const _bgTokenKey = 'auth_token';
const _bgUpdatePath = '/location/update';

class BackgroundLocationService {
  static Future<void> initialize() async {
    final service = FlutterBackgroundService();
    await service.configure(
      androidConfiguration: AndroidConfiguration(
        onStart: _onStart,
        autoStart: false,
        isForegroundMode: true,
        notificationChannelId: 'attendance_tracking',
        initialNotificationTitle: 'Attendance Tracking Active',
        initialNotificationContent: 'Sharing location with employer',
        foregroundServiceNotificationId: 1001,
      ),
      iosConfiguration: IosConfiguration(
        autoStart: false,
        onForeground: _onStart,
        onBackground: _onIosBackground,
      ),
    );
  }

  static Future<void> start() async {
    final service = FlutterBackgroundService();
    final running = await service.isRunning();
    if (!running) await service.startService();
  }

  static Future<void> stop() async {
    final service = FlutterBackgroundService();
    service.invoke('stopService');
  }
}

@pragma('vm:entry-point')
void _onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  if (service is AndroidServiceInstance) {
    service.on('setAsForeground').listen((event) {
      service.setAsForegroundService();
    });
    service.on('setAsBackground').listen((event) {
      service.setAsBackgroundService();
    });
  }

  service.on('stopService').listen((event) {
    service.stopSelf();
  });

  const storage = FlutterSecureStorage();
  final dio = Dio(BaseOptions(baseUrl: _bgApiUrl));

  // In-flight guard — prevents stacked location requests if a tick takes
  // longer than the timer interval (slow GPS fix or slow network).
  var busy = false;

  Timer.periodic(const Duration(seconds: _bgUpdateIntervalSeconds), (timer) async {
    if (busy) return;
    busy = true;
    try {
      final token = await storage.read(key: _bgTokenKey);
      if (token == null) {
        timer.cancel();
        service.stopSelf();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      await dio.post(
        _bgUpdatePath,
        data: {
          'latitude': position.latitude,
          'longitude': position.longitude,
          'accuracy': position.accuracy,
          'speed': position.speed,
          'heading': position.heading,
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (service is AndroidServiceInstance) {
        service.setForegroundNotificationInfo(
          title: 'Attendance Tracking Active',
          content:
              'Lat: ${position.latitude.toStringAsFixed(5)}, Lng: ${position.longitude.toStringAsFixed(5)}',
        );
      }
    } catch (e) {
      if (kDebugMode) print('Background location error: $e');
    } finally {
      busy = false;
    }
  });
}

@pragma('vm:entry-point')
Future<bool> _onIosBackground(ServiceInstance service) async {
  return true;
}

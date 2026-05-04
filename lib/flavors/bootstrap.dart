import 'package:flutter/material.dart';
import '../app.dart';
import '../core/config/flavor_config.dart';
import '../core/utils/background_service.dart';
import '../core/utils/service_locator.dart';

/// Bootstraps the app for a given flavor.
/// Called from main_user.dart and main_admin.dart.
Future<void> bootstrap(Flavor flavor) async {
  WidgetsFlutterBinding.ensureInitialized();

  FlavorConfig.init(flavor: flavor);

  await setupLocator();

  // Background location service is only initialized for the user app
  if (FlavorConfig.instance.enableBackgroundLocation) {
    await BackgroundLocationService.initialize();
  }

  runApp(const AttendanceApp());
}

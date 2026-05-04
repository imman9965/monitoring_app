import 'core/config/flavor_config.dart';
import 'flavors/bootstrap.dart';

// Default entry point — runs the employee app.
// For the admin build use: flutter run -t lib/main_admin.dart
void main() => bootstrap(Flavor.user);

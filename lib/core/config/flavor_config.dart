/// App flavor — determines whether this build is for end-employees
/// or for the admin/management.
///
/// Set via:
///   flutter run --flavor user --dart-define=FLAVOR=user
///   flutter run --flavor admin --dart-define=FLAVOR=admin
enum Flavor { user, admin }

class FlavorConfig {
  final Flavor flavor;
  final String appName;
  final String apiUrl;
  final String socketUrl;
  final bool enableBackgroundLocation;
  final bool enableAdminFeatures;

  const FlavorConfig._({
    required this.flavor,
    required this.appName,
    required this.apiUrl,
    required this.socketUrl,
    required this.enableBackgroundLocation,
    required this.enableAdminFeatures,
  });

  static FlavorConfig? _instance;
  static FlavorConfig get instance {
    if (_instance == null) {
      throw StateError('FlavorConfig not initialized. Call FlavorConfig.init() first.');
    }
    return _instance!;
  }

  static bool get isUser => instance.flavor == Flavor.user;
  static bool get isAdmin => instance.flavor == Flavor.admin;

  static void init({required Flavor flavor}) {
    const apiUrl = String.fromEnvironment(
      'API_URL',
      defaultValue: 'http://10.0.2.2:5000/api',
    );
    const socketUrl = String.fromEnvironment(
      'SOCKET_URL',
      defaultValue: 'http://10.0.2.2:5000',
    );

    _instance = FlavorConfig._(
      flavor: flavor,
      appName: flavor == Flavor.admin ? 'Attendance Admin' : 'Attendance',
      apiUrl: apiUrl,
      socketUrl: socketUrl,
      // The user flavor needs background location for live tracking;
      // admin flavor does not (admins only watch).
      enableBackgroundLocation: flavor == Flavor.user,
      enableAdminFeatures: flavor == Flavor.admin,
    );
  }
}

import '../config/flavor_config.dart';

class AppConstants {
  static String get baseUrl => FlavorConfig.instance.apiUrl;
  static String get socketUrl => FlavorConfig.instance.socketUrl;

  static const Duration locationUpdateInterval = Duration(seconds: 7);
  static const Duration apiTimeout = Duration(seconds: 30);

  // Storage keys
  static const String tokenKey = 'auth_token';
  static const String userKey = 'auth_user';


  static const String mapsApiKey = String.fromEnvironment(
    'MAPS_KEY',
    defaultValue: 'AIzaSyDP25Rp5yBYBy7casKRmWo_MESZDkZrqhk',
  );

}

class ApiPaths {
  // Auth
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String me = '/auth/me';
  static const String otpRequest = '/auth/otp/request';
  static const String otpVerify = '/auth/otp/verify';

  // Attendance
  static const String checkIn = '/attendance/check-in';
  static const String checkOut = '/attendance/check-out';
  static const String myAttendance = '/attendance/me';
  static const String currentStatus = '/attendance/me/status';
  static const String allAttendance = '/attendance/all';

  // Location
  static const String updateLocation = '/location/update';
  static const String liveLocations = '/location/live';

  // Geofence
  static const String activeGeofence = '/geofence/active';
  static const String geofences = '/geofence';

  // Admin
  static const String dashboard = '/admin/dashboard';
  static const String employees = '/admin/employees';

  // Chat
  static const String chatRooms = '/chat/rooms';
  static const String chatContacts = '/chat/contacts';
  static const String chatDirectRoom = '/chat/rooms/direct';
  static const String chatCreateGroup = '/chat/rooms/group';
  static String chatRoomDetail(int roomId) => '/chat/rooms/$roomId';
  static String chatMessages(int roomId) => '/chat/rooms/$roomId/messages';
  static String chatRoomMembers(int roomId) => '/chat/rooms/$roomId/members';
  static String chatRoomMember(int roomId, int userId) =>
      '/chat/rooms/$roomId/members/$userId';
}

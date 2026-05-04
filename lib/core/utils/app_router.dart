import 'package:go_router/go_router.dart';
import '../../features/admin/presentation/pages/admin_dashboard_page.dart';
import '../../features/admin/presentation/pages/attendance_logs_page.dart';
import '../../features/admin/presentation/pages/employees_page.dart';
import '../../features/admin/presentation/pages/geofence_page.dart';
import '../../features/admin/presentation/pages/live_map_page.dart';
import '../../features/attendance/presentation/pages/attendance_history_page.dart';
import '../../features/attendance/presentation/pages/home_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/otp_page.dart';
import '../../features/auth/presentation/pages/splash_page.dart';
import '../../features/chat/presentation/pages/chat_list_page.dart';
import '../../features/chat/presentation/pages/chat_room_page.dart';
import '../../features/chat/presentation/pages/group_info_page.dart';
import '../../features/chat/presentation/pages/new_chat_page.dart';

class AppRouter {
  static final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, __) => const SplashPage()),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(
        path: '/otp',
        builder: (_, state) {
          final extra = state.extra as Map<String, dynamic>?;
          if (extra == null) return const LoginPage();
          return OtpPage(
            phone: extra['phone'] as String,
            expiresIn: extra['expiresIn'] as int,
            devCode: extra['devCode'] as String?,
          );
        },
      ),

      // Employee
      GoRoute(path: '/home', builder: (_, __) => const HomePage()),
      GoRoute(path: '/history', builder: (_, __) => const AttendanceHistoryPage()),

      // Admin
      GoRoute(path: '/admin', builder: (_, __) => const AdminDashboardPage()),
      GoRoute(path: '/admin/map', builder: (_, __) => const LiveMapPage()),
      GoRoute(path: '/admin/employees', builder: (_, __) => const EmployeesPage()),
      GoRoute(path: '/admin/attendance', builder: (_, __) => const AttendanceLogsPage()),
      GoRoute(path: '/admin/geofence', builder: (_, __) => const GeofencePage()),

      // Chat
      GoRoute(path: '/chat', builder: (_, __) => const ChatListPage()),
      GoRoute(path: '/chat/new', builder: (_, __) => const NewChatPage()),
      GoRoute(
        path: '/chat/room/:id',
        builder: (_, state) {
          final id = int.parse(state.pathParameters['id']!);
          final extra = state.extra as Map<String, dynamic>?;
          return ChatRoomPage(
            roomId: id,
            title: extra?['title'] as String?,
            roomType: extra?['roomType'] as String?,
          );
        },
      ),
      GoRoute(
        path: '/chat/group/:id',
        builder: (_, state) {
          final id = int.parse(state.pathParameters['id']!);
          return GroupInfoPage(roomId: id);
        },
      ),
    ],
  );
}

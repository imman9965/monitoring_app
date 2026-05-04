import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/config/flavor_config.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_router.dart';
import 'core/utils/service_locator.dart';
import 'features/admin/logic/bloc/admin_bloc.dart';
import 'features/attendance/logic/bloc/attendance_bloc.dart';
import 'features/auth/logic/bloc/auth_bloc.dart';
import 'features/chat/logic/bloc/chat_list_bloc.dart';
import 'features/chat/logic/bloc/chat_room_bloc.dart';
import 'features/chat/logic/bloc/group_info_bloc.dart';
import 'features/location/logic/bloc/location_bloc.dart';

class AttendanceApp extends StatelessWidget {
  const AttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    final flavor = FlavorConfig.instance;

    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<AuthBloc>()),
        BlocProvider(create: (_) => sl<AttendanceBloc>()),
        BlocProvider(create: (_) => sl<LocationBloc>()),
        BlocProvider(create: (_) => sl<AdminBloc>()),
        BlocProvider(create: (_) => sl<ChatListBloc>()),
        BlocProvider(create: (_) => sl<ChatRoomBloc>()),
        BlocProvider(create: (_) => sl<GroupInfoBloc>()),
      ],
      child: MaterialApp.router(
        title: flavor.appName,
        debugShowCheckedModeBanner: false,
        theme: flavor.flavor == Flavor.admin
            ? AppTheme.adminTheme
            : AppTheme.lightTheme,
        routerConfig: AppRouter.router,
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../config/flavor_config.dart';
import '../theme/app_theme.dart';
import '../../features/auth/data/models/user_model.dart';
import '../../features/auth/logic/bloc/auth_bloc.dart';

/// Returns true if the user passes the flavor check and navigation was performed.
/// Returns false if the user was rejected (logged out and redirected to /login).
///
/// Call this from any BlocListener that handles [AuthAuthenticated] to avoid
/// duplicating the flavor enforcement logic across splash, login, and OTP pages.
bool handleFlavorAuth(BuildContext context, UserModel user) {
  final isAdminBuild = FlavorConfig.isAdmin;

  if (isAdminBuild && !user.isAdmin) {
    context.read<AuthBloc>().add(AuthLogoutRequested());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('This app is for administrators only'),
        backgroundColor: AppTheme.danger,
      ),
    );
    context.go('/login');
    return false;
  }

  if (!isAdminBuild && user.isAdmin) {
    context.read<AuthBloc>().add(AuthLogoutRequested());
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Admins must use the Admin app'),
        backgroundColor: AppTheme.danger,
      ),
    );
    context.go('/login');
    return false;
  }

  // Passed — navigate to the right home screen
  context.go(user.isAdmin ? '/admin' : '/home');
  return true;
}

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/background_service.dart';
import '../../../auth/logic/bloc/auth_bloc.dart';
import '../../logic/bloc/attendance_bloc.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    context.read<AttendanceBloc>().add(LoadStatusRequested());
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    if (authState is! AuthAuthenticated) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = authState.user;

    return Scaffold(
      appBar: AppBar(
        title: Text('Hi, ${user.name.split(' ').first}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.chat_bubble_outline),
            tooltip: 'Chats',
            onPressed: () => context.push('/chat'),
          ),
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'History',
            onPressed: () => context.push('/history'),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              context.read<AuthBloc>().add(AuthLogoutRequested());
              BackgroundLocationService.stop();
              context.go('/login');
            },
          ),
        ],
      ),
      body: BlocConsumer<AttendanceBloc, AttendanceState>(
        listener: (context, state) {
          if (state is AttendanceSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppTheme.secondary,
              ),
            );
            // Start background tracking after first check-in
            if (state.attendance.isCheckedIn) {
              BackgroundLocationService.start();
            } else {
              BackgroundLocationService.stop();
            }
            context.read<AttendanceBloc>().add(LoadStatusRequested());
          } else if (state is AttendanceStatusLoaded) {
            // Re-arm tracking after relaunch: if the server still has us
            // checked in (e.g., the app was killed mid-shift), the foreground
            // service needs to restart — start() is idempotent.
            if (state.isCheckedIn) {
              BackgroundLocationService.start();
            } else {
              BackgroundLocationService.stop();
            }
          } else if (state is AttendanceFailure) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppTheme.danger,
                duration: const Duration(seconds: 4),
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is AttendanceLoading || state is AttendanceInitial) {
            return const Center(child: CircularProgressIndicator());
          }

          bool checkedIn = false;
          DateTime? checkInTime;
          if (state is AttendanceStatusLoaded) {
            checkedIn = state.isCheckedIn;
            checkInTime = state.current?.checkIn;
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<AttendanceBloc>().add(LoadStatusRequested());
              await Future.delayed(const Duration(milliseconds: 800));
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _buildClockCard(),
                const SizedBox(height: 16),
                _buildStatusCard(checkedIn, checkInTime),
                const SizedBox(height: 24),
                _buildActionButton(state, checkedIn),
                const SizedBox(height: 16),
                _buildInfoCard(),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildClockCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              DateFormat('EEEE, MMM d, yyyy').format(_now),
              style: const TextStyle(fontSize: 14, color: AppTheme.textMuted),
            ),
            const SizedBox(height: 8),
            Text(
              DateFormat('HH:mm:ss').format(_now),
              style: const TextStyle(
                fontSize: 48,
                fontWeight: FontWeight.bold,
                color: AppTheme.textDark,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusCard(bool checkedIn, DateTime? checkInTime) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: (checkedIn ? AppTheme.secondary : AppTheme.textMuted).withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                checkedIn ? Icons.check_circle : Icons.access_time,
                color: checkedIn ? AppTheme.secondary : AppTheme.textMuted,
                size: 28,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    checkedIn ? 'Currently Working' : 'Not Checked In',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    checkedIn && checkInTime != null
                        ? 'Since ${DateFormat('HH:mm').format(checkInTime.toLocal())}'
                        : 'Tap below to check in',
                    style: const TextStyle(fontSize: 14, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(AttendanceState state, bool checkedIn) {
    final loading = state is AttendanceProcessing;
    return SizedBox(
      height: 56,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: checkedIn ? AppTheme.danger : AppTheme.secondary,
        ),
        icon: loading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
              )
            : Icon(checkedIn ? Icons.logout : Icons.login),
        label: Text(
          loading ? 'Processing...' : (checkedIn ? 'Check Out' : 'Check In'),
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
        ),
        onPressed: loading
            ? null
            : () {
                context.read<AttendanceBloc>().add(
                      checkedIn ? CheckOutRequested() : CheckInRequested(),
                    );
              },
      ),
    );
  }

  Widget _buildInfoCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: const [
            Icon(Icons.info_outline, color: AppTheme.primary),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'You must be inside the office geofence to check in or out. Live location is shared while you\'re checked in.',
                style: TextStyle(fontSize: 13, color: AppTheme.textMuted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/logic/bloc/auth_bloc.dart';
import '../../logic/bloc/admin_bloc.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  int _currentTab = 0;

  @override
  void initState() {
    super.initState();
    context.read<AdminBloc>().add(LoadDashboard());
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<AdminBloc>().add(LoadDashboard()),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              context.read<AuthBloc>().add(AuthLogoutRequested());
              context.go('/login');
            },
          ),
        ],
      ),
      drawer: isWide ? null : _buildDrawer(),
      body: isWide
          ? Row(
              children: [
                SizedBox(width: 240, child: _buildSidebar()),
                const VerticalDivider(width: 1),
                Expanded(child: _buildContent()),
              ],
            )
          : _buildContent(),
    );
  }

  Widget _buildDrawer() {
    return Drawer(child: _buildSidebar());
  }

  Widget _buildSidebar() {
    final items = [
      ('Overview', Icons.dashboard_outlined, 0),
      ('Live Map', Icons.map_outlined, 1),
      ('Employees', Icons.people_outline, 2),
      ('Attendance', Icons.fact_check_outlined, 3),
      ('Geofence', Icons.location_searching, 4),
      ('Chat', Icons.chat_bubble_outline, 5),
    ];

    return Container(
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'Navigation',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMuted,
                letterSpacing: 1.2,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...items.map((item) {
            final selected = _currentTab == item.$3;
            return ListTile(
              leading: Icon(item.$2,
                  color: selected ? AppTheme.primary : AppTheme.textMuted),
              title: Text(
                item.$1,
                style: TextStyle(
                  color: selected ? AppTheme.primary : AppTheme.textDark,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                ),
              ),
              selected: selected,
              selectedTileColor: AppTheme.primary.withOpacity(0.08),
              onTap: () {
                setState(() => _currentTab = item.$3);
                if (Navigator.of(context).canPop()) Navigator.pop(context);
                _handleTab(item.$3);
              },
            );
          }),
        ],
      ),
    );
  }

  void _handleTab(int tab) {
    switch (tab) {
      case 1:
        context.push('/admin/map');
        break;
      case 2:
        context.push('/admin/employees');
        break;
      case 3:
        context.push('/admin/attendance');
        break;
      case 4:
        context.push('/admin/geofence');
        break;
      case 5:
        context.push('/chat');
        break;
    }
  }

  Widget _buildContent() {
    return BlocBuilder<AdminBloc, AdminState>(
      builder: (context, state) {
        if (state is AdminLoading || state is AdminInitial) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is AdminError) {
          return Center(child: Text(state.message));
        }
        if (state is DashboardLoaded) {
          return RefreshIndicator(
            onRefresh: () async {
              context.read<AdminBloc>().add(LoadDashboard());
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                const Text(
                  'Overview',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Real-time snapshot of your workforce',
                  style: TextStyle(color: AppTheme.textMuted),
                ),
                const SizedBox(height: 20),
                _StatGrid(stats: state.stats),
                const SizedBox(height: 24),
                const Text('Quick Actions',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                _QuickActions(),
                const SizedBox(height: 24),
                const Text('Recent Employees',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                ...state.employees.take(5).map((e) => Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.primary.withOpacity(0.1),
                          child: Text(
                            e.name.isNotEmpty ? e.name[0].toUpperCase() : '?',
                            style: const TextStyle(
                                color: AppTheme.primary, fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Text(e.name),
                        subtitle: Text(e.email),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: e.isAdmin
                                ? AppTheme.warning.withOpacity(0.15)
                                : AppTheme.secondary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            e.role.toUpperCase(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: e.isAdmin ? AppTheme.warning : AppTheme.secondary,
                            ),
                          ),
                        ),
                      ),
                    )),
              ],
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}

class _StatGrid extends StatelessWidget {
  final dynamic stats;
  const _StatGrid({required this.stats});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final crossCount = width >= 900 ? 4 : (width >= 500 ? 2 : 2);

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: crossCount,
      childAspectRatio: 1.5,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      children: [
        _StatCard(
          label: 'Total Employees',
          value: stats.totalEmployees.toString(),
          icon: Icons.people,
          color: AppTheme.primary,
        ),
        _StatCard(
          label: 'Active Now',
          value: stats.currentlyCheckedIn.toString(),
          icon: Icons.timelapse,
          color: AppTheme.secondary,
        ),
        _StatCard(
          label: 'Today',
          value: stats.todayAttendance.toString(),
          icon: Icons.today,
          color: AppTheme.warning,
        ),
        _StatCard(
          label: 'This Week',
          value: stats.weekAttendance.toString(),
          icon: Icons.calendar_view_week,
          color: const Color(0xFF8B5CF6),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(label,
                    style: const TextStyle(fontSize: 13, color: AppTheme.textMuted)),
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
              ],
            ),
            Text(
              value,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _ActionChip(
          icon: Icons.map,
          label: 'Live Map',
          onTap: () => context.push('/admin/map'),
        ),
        _ActionChip(
          icon: Icons.fact_check,
          label: 'Attendance Logs',
          onTap: () => context.push('/admin/attendance'),
        ),
        _ActionChip(
          icon: Icons.people,
          label: 'Employees',
          onTap: () => context.push('/admin/employees'),
        ),
        _ActionChip(
          icon: Icons.location_searching,
          label: 'Geofence',
          onTap: () => context.push('/admin/geofence'),
        ),
        _ActionChip(
          icon: Icons.chat_bubble_outline,
          label: 'Chat',
          onTap: () => context.push('/chat'),
        ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _ActionChip({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppTheme.primary),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }
}

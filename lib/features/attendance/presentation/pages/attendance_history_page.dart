import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/models/attendance_model.dart';
import '../../logic/bloc/attendance_bloc.dart';

class AttendanceHistoryPage extends StatefulWidget {
  const AttendanceHistoryPage({super.key});

  @override
  State<AttendanceHistoryPage> createState() => _AttendanceHistoryPageState();
}

class _AttendanceHistoryPageState extends State<AttendanceHistoryPage> {
  DateTimeRange? _range;

  @override
  void initState() {
    super.initState();
    context.read<AttendanceBloc>().add(const LoadHistoryRequested());
  }

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      initialDateRange: _range,
    );
    if (r != null && mounted) {
      setState(() => _range = r);
      context.read<AttendanceBloc>().add(LoadHistoryRequested(from: r.start, to: r.end));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Attendance History'),
        actions: [
          IconButton(icon: const Icon(Icons.filter_alt_outlined), onPressed: _pickRange),
          if (_range != null)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                setState(() => _range = null);
                context.read<AttendanceBloc>().add(const LoadHistoryRequested());
              },
            ),
        ],
      ),
      body: BlocBuilder<AttendanceBloc, AttendanceState>(
        builder: (context, state) {
          if (state is AttendanceLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is AttendanceFailure) {
            return Center(child: Text(state.message));
          }
          if (state is AttendanceHistoryLoaded) {
            if (state.history.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.event_busy, size: 64, color: AppTheme.textMuted),
                    SizedBox(height: 16),
                    Text('No attendance records yet', style: TextStyle(color: AppTheme.textMuted)),
                  ],
                ),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: state.history.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) => _AttendanceTile(record: state.history[i]),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _AttendanceTile extends StatelessWidget {
  final AttendanceModel record;
  const _AttendanceTile({required this.record});

  @override
  Widget build(BuildContext context) {
    final dur = record.duration;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppTheme.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Center(
                child: Text(
                  DateFormat('dd').format(record.checkIn.toLocal()),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat('EEE, MMM d').format(record.checkIn.toLocal()),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'In: ${DateFormat('HH:mm').format(record.checkIn.toLocal())}'
                    '${record.checkOut != null ? '   Out: ${DateFormat('HH:mm').format(record.checkOut!.toLocal())}' : '   • Active'}',
                    style: const TextStyle(fontSize: 13, color: AppTheme.textMuted),
                  ),
                ],
              ),
            ),
            if (dur != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.secondary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${dur.inHours}h ${dur.inMinutes.remainder(60)}m',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.secondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

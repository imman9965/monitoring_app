import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../logic/bloc/admin_bloc.dart';

class AttendanceLogsPage extends StatefulWidget {
  const AttendanceLogsPage({super.key});

  @override
  State<AttendanceLogsPage> createState() => _AttendanceLogsPageState();
}

class _AttendanceLogsPageState extends State<AttendanceLogsPage> {
  DateTimeRange? _range;
  String? _status;

  @override
  void initState() {
    super.initState();
    context.read<AdminBloc>().add(const LoadAllAttendance());
  }

  void _reload() {
    context.read<AdminBloc>().add(LoadAllAttendance(
          from: _range?.start,
          to: _range?.end,
          status: _status,
        ));
  }

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
      initialDateRange: _range,
    );
    if (r != null) {
      setState(() => _range = r);
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance Logs')),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.date_range),
                        onPressed: _pickRange,
                        label: Text(
                          _range == null
                              ? 'Select date range'
                              : '${DateFormat('MMM d').format(_range!.start)} – ${DateFormat('MMM d').format(_range!.end)}',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: const [
                          DropdownMenuItem(value: null, child: Text('All')),
                          DropdownMenuItem(
                              value: 'present', child: Text('Present')),
                          DropdownMenuItem(value: 'late', child: Text('Late')),
                          DropdownMenuItem(
                              value: 'half_day', child: Text('Half Day')),
                        ],
                        onChanged: (v) {
                          setState(() => _status = v);
                          _reload();
                        },
                      ),
                    ),
                  ],
                ),
                if (_range != null || _status != null)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      icon: const Icon(Icons.clear),
                      label: const Text('Clear filters'),
                      onPressed: () {
                        setState(() {
                          _range = null;
                          _status = null;
                        });
                        _reload();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: BlocBuilder<AdminBloc, AdminState>(
              builder: (context, state) {
                if (state is AdminLoading || state is AdminInitial) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is AdminError) {
                  return Center(child: Text(state.message));
                }
                if (state is AttendanceListLoaded) {
                  if (state.attendance.isEmpty) {
                    return const Center(child: Text('No attendance records'));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: state.attendance.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final a = state.attendance[i];
                      final dur = a.duration;
                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor:
                                    AppTheme.primary.withOpacity(0.1),
                                child: Text(
                                  (a.employeeName ?? '?').isNotEmpty
                                      ? (a.employeeName ?? '?')[0].toUpperCase()
                                      : '?',
                                  style: const TextStyle(
                                      color: AppTheme.primary,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(a.employeeName ?? 'Unknown',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 2),
                                    Text(
                                      DateFormat('MMM d, yyyy • HH:mm')
                                              .format(a.checkIn.toLocal()) +
                                          (a.checkOut != null
                                              ? ' → ${DateFormat('HH:mm').format(a.checkOut!.toLocal())}'
                                              : ' • Active'),
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppTheme.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              if (dur != null)
                                Text(
                                  '${dur.inHours}h ${dur.inMinutes.remainder(60)}m',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.secondary,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}

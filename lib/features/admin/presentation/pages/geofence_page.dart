import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/utils/service_locator.dart';
import '../../logic/bloc/admin_bloc.dart';

class GeofencePage extends StatefulWidget {
  const GeofencePage({super.key});

  @override
  State<GeofencePage> createState() => _GeofencePageState();
}

class _GeofencePageState extends State<GeofencePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController(text: 'Office');
  final _radiusCtrl = TextEditingController(text: '200');
  LatLng _center = const LatLng(13.0827, 80.2707);
  Completer<GoogleMapController> _mapController = Completer();

  @override
  void initState() {
    super.initState();
    _initLocation();
  }

  Future<void> _initLocation() async {
    final loc = sl<LocationService>();
    final ok = await loc.ensurePermissions();
    if (!ok) return;
    try {
      final pos = await loc.getCurrentPosition();
      setState(() => _center = LatLng(pos.latitude, pos.longitude));
      final ctrl = await _mapController.future;
      ctrl.animateCamera(CameraUpdate.newLatLng(_center));
    } catch (_) {}
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _radiusCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AdminBloc>().add(SetGeofence(
          name: _nameCtrl.text,
          latitude: _center.latitude,
          longitude: _center.longitude,
          radius: double.parse(_radiusCtrl.text),
        ));
  }

  @override
  Widget build(BuildContext context) {
    final radius = double.tryParse(_radiusCtrl.text) ?? 200;

    return Scaffold(
      appBar: AppBar(title: const Text('Configure Geofence')),
      body: BlocListener<AdminBloc, AdminState>(
        listener: (context, state) {
          if (state is GeofenceUpdated) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Geofence saved successfully'),
                backgroundColor: AppTheme.secondary,
              ),
            );
          } else if (state is AdminError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(state.message), backgroundColor: AppTheme.danger),
            );
          }
        },
        child: Column(
          children: [
            Expanded(
              flex: 3,
              child: GoogleMap(
                initialCameraPosition: CameraPosition(target: _center, zoom: 15),
                onMapCreated: (controller) {
                  if (_mapController.isCompleted) {
                    _mapController = Completer();
                  }
                  _mapController.complete(controller);
                },
                onTap: (pos) => setState(() => _center = pos),
                markers: {
                  Marker(
                    markerId: const MarkerId('center'),
                    position: _center,
                    draggable: true,
                    onDragEnd: (pos) => setState(() => _center = pos),
                  ),
                },
                circles: {
                  Circle(
                    circleId: const CircleId('fence'),
                    center: _center,
                    radius: radius,
                    fillColor: AppTheme.primary.withOpacity(0.15),
                    strokeColor: AppTheme.primary,
                    strokeWidth: 2,
                  ),
                },
                myLocationButtonEnabled: true,
                myLocationEnabled: true,
              ),
            ),
            Expanded(
              flex: 2,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Tap on the map or drag the pin to set office location',
                        style: TextStyle(color: AppTheme.textMuted, fontSize: 13),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(labelText: 'Location name'),
                        validator: (v) =>
                            v == null || v.isEmpty ? 'Required' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _radiusCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Radius (meters)',
                          helperText: 'Recommended: 50–500 meters',
                        ),
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final n = double.tryParse(v ?? '');
                          if (n == null || n < 10 || n > 10000) {
                            return 'Enter a value between 10 and 10000';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _CoordPill(
                                label: 'Lat', value: _center.latitude.toStringAsFixed(6)),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _CoordPill(
                                label: 'Lng', value: _center.longitude.toStringAsFixed(6)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      BlocBuilder<AdminBloc, AdminState>(
                        builder: (context, state) {
                          final loading = state is AdminLoading;
                          return ElevatedButton.icon(
                            onPressed: loading ? null : _save,
                            icon: loading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2))
                                : const Icon(Icons.save),
                            label: const Text('Save Geofence'),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CoordPill extends StatelessWidget {
  final String label;
  final String value;
  const _CoordPill({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
          const SizedBox(height: 2),
          Text(value,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w600, fontFamily: 'monospace')),
        ],
      ),
    );
  }
}

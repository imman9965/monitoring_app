import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../location/data/models/location_model.dart';
import '../../../location/logic/bloc/location_bloc.dart';

class LiveMapPage extends StatefulWidget {
  const LiveMapPage({super.key});

  @override
  State<LiveMapPage> createState() => _LiveMapPageState();
}

class _LiveMapPageState extends State<LiveMapPage> {
  Completer<GoogleMapController> _mapController = Completer();
  // ignore: unused_field
  LiveLocationModel? _selected;
  late final LocationBloc _locationBloc;

  @override
  void initState() {
    super.initState();
    _locationBloc = context.read<LocationBloc>();
    _locationBloc.add(StartLiveTracking());
  }

  @override
  void dispose() {
    _locationBloc.add(StopLiveTracking());
    super.dispose();
  }

  Set<Marker> _buildMarkers(Map<int, LiveLocationModel> locations) {
    return locations.values.map((l) {
      return Marker(
        markerId: MarkerId(l.employeeId.toString()),
        position: LatLng(l.latitude, l.longitude),
        infoWindow: InfoWindow(
          title: l.name,
          snippet: 'Updated ${_relative(l.updatedAt)}',
        ),
        onTap: () => setState(() => _selected = l),
      );
    }).toSet();
  }

  String _relative(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d, HH:mm').format(t);
  }

  Future<void> _focusOn(LiveLocationModel l) async {
    final ctrl = await _mapController.future;
    ctrl.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(l.latitude, l.longitude), 17),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Live Employee Locations')),
      body: BlocBuilder<LocationBloc, LocationState>(
        builder: (context, state) {
          if (state is LocationLoading || state is LocationInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is LocationError) {
            return Center(child: Text(state.message));
          }
          if (state is LiveLocationsLoaded) {
            final locs = state.locations;
            final initial = locs.values.isNotEmpty
                ? LatLng(locs.values.first.latitude, locs.values.first.longitude)
                : const LatLng(13.0827, 80.2707);

            return Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(target: initial, zoom: 14),
                  markers: _buildMarkers(locs),
                  onMapCreated: (controller) {
                    if (_mapController.isCompleted) {
                      _mapController = Completer();
                    }
                    _mapController.complete(controller);
                  },
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const Icon(Icons.circle, color: AppTheme.secondary, size: 10),
                          const SizedBox(width: 8),
                          Text(
                            '${locs.length} employee${locs.length == 1 ? '' : 's'} live',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.refresh),
                            onPressed: () =>
                                context.read<LocationBloc>().add(LoadLiveLocations()),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (locs.isNotEmpty)
                  DraggableScrollableSheet(
                    initialChildSize: 0.25,
                    minChildSize: 0.1,
                    maxChildSize: 0.6,
                    builder: (context, scrollCtrl) {
                      return Container(
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                          boxShadow: [
                            BoxShadow(blurRadius: 12, color: Colors.black12),
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              width: 40,
                              height: 4,
                              decoration: BoxDecoration(
                                color: Colors.grey.shade300,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                            Expanded(
                              child: ListView.separated(
                                controller: scrollCtrl,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemCount: locs.length,
                                separatorBuilder: (_, __) => const Divider(height: 1),
                                itemBuilder: (_, i) {
                                  final l = locs.values.elementAt(i);
                                  return ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor:
                                          AppTheme.primary.withOpacity(0.1),
                                      child: Text(
                                        l.name.isNotEmpty
                                            ? l.name[0].toUpperCase()
                                            : '?',
                                        style: const TextStyle(
                                            color: AppTheme.primary,
                                            fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                    title: Text(l.name),
                                    subtitle: Text(
                                      '${l.latitude.toStringAsFixed(5)}, ${l.longitude.toStringAsFixed(5)}\n'
                                      'Updated ${_relative(l.updatedAt)}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    isThreeLine: true,
                                    onTap: () => _focusOn(l),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

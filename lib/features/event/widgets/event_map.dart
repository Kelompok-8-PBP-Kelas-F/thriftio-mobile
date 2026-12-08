import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:thriftio_mobile/app/theme.dart';
import 'package:thriftio_mobile/features/event/models/event.dart';
import 'package:url_launcher/url_launcher.dart';

class EventMap extends StatefulWidget {
  const EventMap({
    super.key,
    required this.events,
    this.isActive = true,
    this.onEventSelected,
    this.onUserLocationChanged,
  });

  final List<Event> events;
  final bool isActive;
  final ValueChanged<Event>? onEventSelected;
  final ValueChanged<LatLng>? onUserLocationChanged;

  @override
  State<EventMap> createState() => _EventMapState();
}

class _EventMapState extends State<EventMap> {
  final MapController _mapController = MapController();
  LatLng? _userLocation;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) unawaited(_locateUser());
  }

  @override
  void didUpdateWidget(EventMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) {
      unawaited(_locateUser());
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _locateUser() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showLocationMessage(
          'Aktifkan layanan lokasi untuk memusatkan peta di lokasi Anda.',
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _showLocationMessage(
          permission == LocationPermission.deniedForever
              ? 'Izin lokasi ditolak. Aktifkan izin lokasi di pengaturan perangkat.'
              : 'Izin lokasi ditolak. Peta tetap di area default.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;

      final location = LatLng(position.latitude, position.longitude);
      setState(() => _userLocation = location);
      widget.onUserLocationChanged?.call(location);
      if (_mapReady) _mapController.move(location, 12);
    } on TimeoutException {
      _showLocationMessage(
        'Lokasi belum berhasil ditemukan. Periksa GPS dan coba lagi.',
      );
    } on LocationServiceDisabledException {
      _showLocationMessage(
        'Aktifkan layanan lokasi untuk memusatkan peta di lokasi Anda.',
      );
    } on PermissionDeniedException {
      _showLocationMessage('Izin lokasi ditolak. Peta tetap di area default.');
    }
  }

  void _showLocationMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _onMapReady() {
    _mapReady = true;
    final location = _userLocation;
    if (location != null) _mapController.move(location, 12);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    final userLocation = _userLocation;
    final eventsWithCoordinates = widget.events
        .where((event) => event.hasCoordinates)
        .toList(growable: false);

    return AspectRatio(
      aspectRatio: 1.8,
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: c.border, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: c.shadow,
              offset: const Offset(2, 3),
              blurRadius: 0,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Stack(
            children: [
              Positioned.fill(
                child: FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: const LatLng(-6.31, 106.82),
                    initialZoom: 11,
                    minZoom: 6,
                    maxZoom: 18,
                    backgroundColor: c.surfaceAlt,
                    onMapReady: _onMapReady,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.thriftio_mobile',
                      maxZoom: 19,
                    ),
                    MarkerLayer(
                      markers: [
                        if (userLocation != null)
                          Marker(
                            key: const ValueKey('current-user-location'),
                            point: userLocation,
                            width: 28,
                            height: 28,
                            child: const _UserLocationMarker(),
                          ),
                        for (
                          var index = 0;
                          index < eventsWithCoordinates.length;
                          index++
                        )
                          Marker(
                            point: LatLng(
                              eventsWithCoordinates[index].latitude!,
                              eventsWithCoordinates[index].longitude!,
                            ),
                            width: 34,
                            height: 34,
                            child: _EventMarker(
                              number: index + 1,
                              selected: index == 1,
                              onTap: widget.onEventSelected == null
                                  ? null
                                  : () => widget.onEventSelected!(
                                      eventsWithCoordinates[index],
                                    ),
                            ),
                          ),
                      ],
                    ),
                    SimpleAttributionLayer.singleLink(
                      text: '© OpenStreetMap contributors',
                      onTap: () => _openOpenStreetMapCopyright(context),
                      backgroundColor: c.surface.withValues(alpha: 0.9),
                      foregroundColor: c.textPrimary,
                    ),
                  ],
                ),
              ),
              // Positioned(
              //   top: 10,
              //   left: 10,
              //   child: _LocationLabel(
              //     backgroundColor: c.surface,
              //     foregroundColor: c.textPrimary,
              //     borderColor: c.border,
              //   ),
              // ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UserLocationMarker extends StatelessWidget {
  const _UserLocationMarker();

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;
    return Tooltip(
      message: 'Lokasi Anda saat ini',
      child: Semantics(
        label: 'Lokasi Anda saat ini',
        child: Container(
          decoration: BoxDecoration(
            color: c.surface,
            shape: BoxShape.circle,
            border: Border.all(color: Colors.blue, width: 2),
            boxShadow: [
              BoxShadow(
                color: c.shadow,
                offset: const Offset(1, 1),
                blurRadius: 0,
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Container(
            width: 12,
            height: 12,
            decoration: const BoxDecoration(
              color: Colors.blue,
              shape: BoxShape.circle,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _openOpenStreetMapCopyright(BuildContext context) async {
  final opened = await launchUrl(
    Uri.https('www.openstreetmap.org', '/copyright'),
    mode: LaunchMode.externalApplication,
  );
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Halaman atribusi peta tidak dapat dibuka.'),
      ),
    );
  }
}

class _EventMarker extends StatelessWidget {
  const _EventMarker({
    required this.number,
    required this.selected,
    this.onTap,
  });

  final int number;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.thriftColors;

    return Tooltip(
      message: 'Event $number',
      child: Semantics(
        label: 'Lokasi event $number',
        button: onTap != null,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? c.hero : c.accent,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.ink, width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: c.shadow,
                  offset: const Offset(1.5, 1.5),
                  blurRadius: 0,
                ),
              ],
            ),
            child: Text(
              '$number',
              style: TextStyle(
                color: selected ? c.textOnHero : c.textOnAccent,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

void useFakeGeolocator({
  LocationPermission permission = LocationPermission.whileInUse,
  bool serviceEnabled = true,
}) {
  final previousPlatform = GeolocatorPlatform.instance;
  GeolocatorPlatform.instance = _FakeGeolocatorPlatform(
    permission: permission,
    serviceEnabled: serviceEnabled,
  );
  addTearDown(() => GeolocatorPlatform.instance = previousPlatform);
}

class _FakeGeolocatorPlatform extends GeolocatorPlatform {
  _FakeGeolocatorPlatform({
    required this.permission,
    required this.serviceEnabled,
  });

  final LocationPermission permission;
  final bool serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async => permission;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async => Position(
    latitude: -6.2088,
    longitude: 106.8456,
    timestamp: DateTime.utc(2025),
    accuracy: 5,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
}

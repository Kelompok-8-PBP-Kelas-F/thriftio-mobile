import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';

void useFakeGeolocator({
  LocationPermission permission = LocationPermission.whileInUse,
  bool serviceEnabled = true,
  double latitude = -6.2088,
  double longitude = 106.8456,
}) {
  final previousPlatform = GeolocatorPlatform.instance;
  GeolocatorPlatform.instance = _FakeGeolocatorPlatform(
    permission: permission,
    serviceEnabled: serviceEnabled,
    latitude: latitude,
    longitude: longitude,
  );
  addTearDown(() => GeolocatorPlatform.instance = previousPlatform);
}

class _FakeGeolocatorPlatform extends GeolocatorPlatform {
  _FakeGeolocatorPlatform({
    required this.permission,
    required this.serviceEnabled,
    required this.latitude,
    required this.longitude,
  });

  final LocationPermission permission;
  final bool serviceEnabled;
  final double latitude;
  final double longitude;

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
    latitude: latitude,
    longitude: longitude,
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

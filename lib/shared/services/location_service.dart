import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../../core/errors/exceptions.dart';

/// Location data for SOS and other features.
class LocationData {
  final double latitude;
  final double longitude;
  final double? altitude;
  final double? accuracy;
  final DateTime timestamp;

  LocationData({
    required this.latitude,
    required this.longitude,
    this.altitude,
    this.accuracy,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  /// Returns a Google Maps URL for this location.
  String get mapsUrl => 'https://maps.google.com/?q=$latitude,$longitude';

  /// Returns a formatted address string.
  String get coordinateString =>
      '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';

  @override
  String toString() => 'Location($coordinateString)';
}

/// Service for location operations.
///
/// Provides location access for SOS and other features
/// with proper permission handling.
abstract class LocationService {
  /// Gets the current location.
  Future<LocationData> getCurrentLocation();

  /// Gets the last known location (faster but may be stale).
  Future<LocationData?> getLastKnownLocation();

  /// Checks if location services are enabled.
  Future<bool> isLocationServiceEnabled();

  /// Checks if location permission is granted.
  Future<bool> hasPermission();

  /// Requests location permission.
  Future<bool> requestPermission();

  /// Opens location settings.
  Future<bool> openLocationSettings();

  /// Streams location updates.
  Stream<LocationData> getLocationStream();

  /// Stops location streaming.
  void stopLocationStream();
}

/// Implementation of [LocationService].
class LocationServiceImpl implements LocationService {
  StreamSubscription<Position>? _positionSubscription;
  final StreamController<LocationData> _locationController =
      StreamController<LocationData>.broadcast();

  @override
  Future<LocationData> getCurrentLocation() async {
    try {
      // Check if services are enabled
      final serviceEnabled = await isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw const LocationException(
          message: 'Location services are disabled',
          code: 'SERVICE_DISABLED',
        );
      }

      // Check permission
      final hasPermission = await this.hasPermission();
      if (!hasPermission) {
        final granted = await requestPermission();
        if (!granted) {
          throw const LocationException(
            message: 'Location permission denied',
            code: 'PERMISSION_DENIED',
          );
        }
      }

      // Get current position
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      return LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        altitude: position.altitude,
        accuracy: position.accuracy,
        timestamp: position.timestamp,
      );
    } catch (e) {
      if (e is LocationException) rethrow;
      throw LocationException(message: 'Failed to get location: $e');
    }
  }

  @override
  Future<LocationData?> getLastKnownLocation() async {
    try {
      final position = await Geolocator.getLastKnownPosition();

      if (position == null) return null;

      return LocationData(
        latitude: position.latitude,
        longitude: position.longitude,
        altitude: position.altitude,
        accuracy: position.accuracy,
        timestamp: position.timestamp,
      );
    } catch (e) {
      return null;
    }
  }

  @override
  Future<bool> isLocationServiceEnabled() async {
    return await Geolocator.isLocationServiceEnabled();
  }

  @override
  Future<bool> hasPermission() async {
    final permission = await Geolocator.checkPermission();
    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  @override
  Future<bool> requestPermission() async {
    var permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return permission == LocationPermission.always ||
        permission == LocationPermission.whileInUse;
  }

  @override
  Future<bool> openLocationSettings() async {
    return await Geolocator.openLocationSettings();
  }

  @override
  Stream<LocationData> getLocationStream() {
    _positionSubscription?.cancel();

    const locationSettings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Update every 10 meters
    );

    _positionSubscription =
        Geolocator.getPositionStream(locationSettings: locationSettings).listen(
          (position) {
            _locationController.add(
              LocationData(
                latitude: position.latitude,
                longitude: position.longitude,
                altitude: position.altitude,
                accuracy: position.accuracy,
                timestamp: position.timestamp,
              ),
            );
          },
          onError: (error) {
            _locationController.addError(error);
          },
        );

    return _locationController.stream;
  }

  @override
  void stopLocationStream() {
    _positionSubscription?.cancel();
    _positionSubscription = null;
  }
}

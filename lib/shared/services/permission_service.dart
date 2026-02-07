import 'package:permission_handler/permission_handler.dart';

/// Service for handling runtime permissions.
///
/// Provides a clean interface for requesting and checking permissions
/// with proper rationale dialogs.
abstract class PermissionService {
  /// Checks if camera permission is granted.
  Future<bool> isCameraGranted();

  /// Requests camera permission.
  Future<PermissionStatus> requestCamera();

  /// Checks if microphone permission is granted.
  Future<bool> isMicrophoneGranted();

  /// Requests microphone permission.
  Future<PermissionStatus> requestMicrophone();

  /// Checks if location permission is granted.
  Future<bool> isLocationGranted();

  /// Requests location permission.
  Future<PermissionStatus> requestLocation();

  /// Checks if storage permission is granted.
  Future<bool> isStorageGranted();

  /// Requests storage permission.
  Future<PermissionStatus> requestStorage();

  /// Requests all permissions needed for the app.
  Future<Map<Permission, PermissionStatus>> requestAllPermissions();

  /// Opens app settings for manual permission management.
  Future<bool> openSettings();

  /// Checks if a permission is permanently denied.
  Future<bool> isPermanentlyDenied(Permission permission);
}

/// Implementation of [PermissionService].
class PermissionServiceImpl implements PermissionService {
  @override
  Future<bool> isCameraGranted() async {
    return await Permission.camera.isGranted;
  }

  @override
  Future<PermissionStatus> requestCamera() async {
    return await Permission.camera.request();
  }

  @override
  Future<bool> isMicrophoneGranted() async {
    return await Permission.microphone.isGranted;
  }

  @override
  Future<PermissionStatus> requestMicrophone() async {
    return await Permission.microphone.request();
  }

  @override
  Future<bool> isLocationGranted() async {
    return await Permission.location.isGranted;
  }

  @override
  Future<PermissionStatus> requestLocation() async {
    return await Permission.location.request();
  }

  @override
  Future<bool> isStorageGranted() async {
    // On Android 13+, storage permission is handled differently
    return await Permission.storage.isGranted ||
        await Permission.photos.isGranted;
  }

  @override
  Future<PermissionStatus> requestStorage() async {
    // Request appropriate storage permission based on Android version
    final status = await Permission.storage.request();
    if (status.isDenied) {
      return await Permission.photos.request();
    }
    return status;
  }

  @override
  Future<Map<Permission, PermissionStatus>> requestAllPermissions() async {
    return await [
      Permission.camera,
      Permission.microphone,
      Permission.location,
    ].request();
  }

  @override
  Future<bool> openSettings() async {
    return await openAppSettings();
  }

  @override
  Future<bool> isPermanentlyDenied(Permission permission) async {
    return await permission.isPermanentlyDenied;
  }
}

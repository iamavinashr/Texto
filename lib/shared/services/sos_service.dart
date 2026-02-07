import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';

import 'location_service.dart';
import 'storage_service.dart';
import 'logging_service.dart';
import '../../core/errors/exceptions.dart';

/// Emergency contact for SOS feature.
class EmergencyContact {
  final int? id;
  final String name;
  final String phone;
  final String? email;
  final bool notifySms;
  final bool notifyWebhook;
  final String? webhookUrl;
  final DateTime? createdAt;

  const EmergencyContact({
    this.id,
    required this.name,
    required this.phone,
    this.email,
    this.notifySms = true,
    this.notifyWebhook = false,
    this.webhookUrl,
    this.createdAt,
  });

  Map<String, dynamic> toMap() => {
    'name': name,
    'phone': phone,
    'email': email,
    'notify_sms': notifySms ? 1 : 0,
    'notify_webhook': notifyWebhook ? 1 : 0,
    'webhook_url': webhookUrl,
  };

  factory EmergencyContact.fromMap(Map<String, dynamic> map) =>
      EmergencyContact(
        id: map['id'] as int?,
        name: map['name'] as String,
        phone: map['phone'] as String,
        email: map['email'] as String?,
        notifySms: (map['notify_sms'] as int?) == 1,
        notifyWebhook: (map['notify_webhook'] as int?) == 1,
        webhookUrl: map['webhook_url'] as String?,
        createdAt: map['created_at'] != null
            ? DateTime.parse(map['created_at'] as String)
            : null,
      );
}

/// SOS message payload.
class SosPayload {
  final String message;
  final LocationData? location;
  final String? imageBase64;
  final DateTime timestamp;
  final List<EmergencyContact> contacts;

  SosPayload({
    required this.message,
    this.location,
    this.imageBase64,
    required this.contacts,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'message': message,
    'timestamp': timestamp.toIso8601String(),
    if (location != null)
      'location': {
        'latitude': location!.latitude,
        'longitude': location!.longitude,
        'maps_url': location!.mapsUrl,
      },
    if (imageBase64 != null) 'image': imageBase64,
    'contacts': contacts
        .map((c) => {'name': c.name, 'phone': c.phone, 'email': c.email})
        .toList(),
  };

  String get shareText {
    final buffer = StringBuffer();
    buffer.writeln('🆘 EMERGENCY SOS');
    buffer.writeln();
    buffer.writeln(message);
    buffer.writeln();
    buffer.writeln('Sent at: ${timestamp.toLocal()}');

    if (location != null) {
      buffer.writeln();
      buffer.writeln('📍 Location:');
      buffer.writeln(location!.coordinateString);
      buffer.writeln(location!.mapsUrl);
    }

    buffer.writeln();
    buffer.writeln('Sent via TEXTO app');

    return buffer.toString();
  }
}

/// Result of an SOS send attempt.
class SosResult {
  final bool success;
  final String message;
  final Map<String, bool> contactResults;

  const SosResult({
    required this.success,
    required this.message,
    this.contactResults = const {},
  });
}

/// Service for SOS emergency functionality.
///
/// Handles emergency contact management, message composition,
/// and sending via platform sharing and webhooks.
abstract class SosService {
  /// Initializes the SOS service.
  Future<void> init();

  /// Adds an emergency contact.
  Future<int> addContact(EmergencyContact contact);

  /// Updates an emergency contact.
  Future<void> updateContact(EmergencyContact contact);

  /// Deletes an emergency contact.
  Future<void> deleteContact(int id);

  /// Gets all emergency contacts.
  Future<List<EmergencyContact>> getContacts();

  /// Sends an SOS message.
  Future<SosResult> sendSos({
    required String message,
    bool includeLocation = true,
    String? imageBase64,
  });

  /// Opens the platform share sheet with SOS message.
  Future<void> shareSos(SosPayload payload);

  /// Sends SOS to webhook endpoints.
  Future<Map<String, bool>> sendToWebhooks(SosPayload payload);

  /// Checks if SOS can be sent (rate limiting).
  bool canSendSos();

  /// Gets the cooldown time remaining before next SOS can be sent.
  Duration get cooldownRemaining;
}

/// Implementation of [SosService].
class SosServiceImpl implements SosService {
  final LocationService _locationService;
  final StorageService _storageService;
  final LoggingService _loggingService;

  static const int _maxContacts = 5;
  static const Duration _sosCooldown = Duration(minutes: 1);

  DateTime? _lastSosSent;

  SosServiceImpl({
    required LocationService locationService,
    required StorageService storageService,
    required LoggingService loggingService,
  }) : _locationService = locationService,
       _storageService = storageService,
       _loggingService = loggingService;

  @override
  Future<void> init() async {
    _loggingService.info('SosService initialized', tag: 'SosService');
  }

  @override
  Future<int> addContact(EmergencyContact contact) async {
    final contacts = await getContacts();

    if (contacts.length >= _maxContacts) {
      throw const SosException(
        message: 'Maximum number of contacts reached (5)',
        code: 'MAX_CONTACTS',
      );
    }

    return await _storageService.saveEmergencyContact(contact.toMap());
  }

  @override
  Future<void> updateContact(EmergencyContact contact) async {
    if (contact.id == null) {
      throw const SosException(
        message: 'Contact ID is required for update',
        code: 'INVALID_ID',
      );
    }

    await _storageService.updateEmergencyContact(contact.id!, contact.toMap());
  }

  @override
  Future<void> deleteContact(int id) async {
    await _storageService.deleteEmergencyContact(id);
  }

  @override
  Future<List<EmergencyContact>> getContacts() async {
    final maps = await _storageService.getEmergencyContacts();
    return maps.map((m) => EmergencyContact.fromMap(m)).toList();
  }

  @override
  Future<SosResult> sendSos({
    required String message,
    bool includeLocation = true,
    String? imageBase64,
  }) async {
    if (!canSendSos()) {
      return SosResult(
        success: false,
        message:
            'Please wait ${cooldownRemaining.inSeconds} seconds before sending another SOS',
      );
    }

    try {
      final contacts = await getContacts();

      if (contacts.isEmpty) {
        return const SosResult(
          success: false,
          message: 'No emergency contacts configured',
        );
      }

      LocationData? location;
      if (includeLocation) {
        try {
          location = await _locationService.getCurrentLocation();
        } catch (e) {
          _loggingService.warning(
            'Failed to get location for SOS: $e',
            tag: 'SosService',
          );
        }
      }

      final payload = SosPayload(
        message: message,
        location: location,
        imageBase64: imageBase64,
        contacts: contacts,
      );

      // Send to webhooks
      final webhookResults = await sendToWebhooks(payload);

      // Open share sheet
      await shareSos(payload);

      _lastSosSent = DateTime.now();

      _loggingService.info('SOS sent successfully', tag: 'SosService');

      return SosResult(
        success: true,
        message: 'SOS sent successfully',
        contactResults: webhookResults,
      );
    } catch (e, stackTrace) {
      _loggingService.error(
        'Failed to send SOS',
        tag: 'SosService',
        error: e,
        stackTrace: stackTrace,
      );

      return SosResult(success: false, message: 'Failed to send SOS: $e');
    }
  }

  @override
  Future<void> shareSos(SosPayload payload) async {
    await Share.share(payload.shareText, subject: '🆘 EMERGENCY SOS');
  }

  @override
  Future<Map<String, bool>> sendToWebhooks(SosPayload payload) async {
    final results = <String, bool>{};

    for (final contact in payload.contacts) {
      if (contact.notifyWebhook && contact.webhookUrl != null) {
        try {
          final response = await http
              .post(
                Uri.parse(contact.webhookUrl!),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode(payload.toJson()),
              )
              .timeout(const Duration(seconds: 10));

          results[contact.name] =
              response.statusCode >= 200 && response.statusCode < 300;
        } catch (e) {
          _loggingService.error(
            'Failed to send to webhook for ${contact.name}',
            tag: 'SosService',
            error: e,
          );
          results[contact.name] = false;
        }
      }
    }

    return results;
  }

  @override
  bool canSendSos() {
    if (_lastSosSent == null) return true;
    return DateTime.now().difference(_lastSosSent!) > _sosCooldown;
  }

  @override
  Duration get cooldownRemaining {
    if (_lastSosSent == null) return Duration.zero;

    final elapsed = DateTime.now().difference(_lastSosSent!);
    final remaining = _sosCooldown - elapsed;

    return remaining.isNegative ? Duration.zero : remaining;
  }
}

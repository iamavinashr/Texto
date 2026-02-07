import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

import '../../core/errors/exceptions.dart';

/// Service for encrypted local storage operations.
///
/// Provides secure storage for sensitive data and SQLite database
/// for transcripts, settings, and emergency contacts.
abstract class StorageService {
  /// Initializes the storage service and database.
  Future<void> init();

  /// Stores a secure key-value pair (encrypted).
  Future<void> saveSecure(String key, String value);

  /// Retrieves a secure value by key.
  Future<String?> getSecure(String key);

  /// Deletes a secure key-value pair.
  Future<void> deleteSecure(String key);

  /// Stores app settings.
  Future<void> saveSettings(Map<String, dynamic> settings);

  /// Retrieves app settings.
  Future<Map<String, dynamic>?> getSettings();

  /// Saves a transcript to the database.
  Future<int> saveTranscript(Map<String, dynamic> transcript);

  /// Retrieves all transcripts.
  Future<List<Map<String, dynamic>>> getTranscripts();

  /// Deletes a transcript by ID.
  Future<void> deleteTranscript(int id);

  /// Deletes transcripts older than the specified number of days.
  Future<void> deleteOldTranscripts(int olderThanDays);

  /// Saves an emergency contact.
  Future<int> saveEmergencyContact(Map<String, dynamic> contact);

  /// Retrieves all emergency contacts.
  Future<List<Map<String, dynamic>>> getEmergencyContacts();

  /// Updates an emergency contact.
  Future<void> updateEmergencyContact(int id, Map<String, dynamic> contact);

  /// Deletes an emergency contact.
  Future<void> deleteEmergencyContact(int id);

  /// Clears all data from the database.
  Future<void> clearAllData();

  /// Checks if onboarding has been completed.
  Future<bool> isOnboardingComplete();

  /// Marks onboarding as complete.
  Future<void> setOnboardingComplete();
}

/// Implementation of [StorageService].
class StorageServiceImpl implements StorageService {
  static const String _dbName = 'texto.db';
  static const int _dbVersion = 1;

  FlutterSecureStorage? _secureStorage;
  Database? _database;

  // In-memory fallback for web
  final Map<String, String> _webSecureStorage = {};
  final Map<String, dynamic> _webSettings = {};
  final List<Map<String, dynamic>> _webTranscripts = [];
  final List<Map<String, dynamic>> _webContacts = [];
  bool _webOnboardingComplete = false;
  bool _isWeb = false;

  @override
  Future<void> init() async {
    _isWeb = kIsWeb;

    if (!_isWeb) {
      _secureStorage = const FlutterSecureStorage(
        aOptions: AndroidOptions(encryptedSharedPreferences: true),
      );
      await _initDatabase();
    }
    // On web, we use in-memory storage (not persistent)
  }

  Future<void> _initDatabase() async {
    if (_isWeb) return;

    try {
      final databasePath = await getDatabasesPath();
      final path = join(databasePath, _dbName);

      _database = await openDatabase(
        path,
        version: _dbVersion,
        onCreate: _onCreate,
      );
    } catch (e) {
      // Database not supported on this platform
      // ignore error - web doesn't support sqflite
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Transcripts table
    await db.execute('''
      CREATE TABLE transcripts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        content TEXT NOT NULL,
        created_at TEXT NOT NULL,
        duration_seconds INTEGER,
        type TEXT DEFAULT 'speech'
      )
    ''');

    // Emergency contacts table
    await db.execute('''
      CREATE TABLE emergency_contacts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT NOT NULL,
        email TEXT,
        notify_sms INTEGER DEFAULT 1,
        notify_webhook INTEGER DEFAULT 0,
        webhook_url TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    // Settings table
    await db.execute('''
      CREATE TABLE settings (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        data TEXT NOT NULL
      )
    ''');
  }

  Database get _db {
    if (_database == null) {
      throw const StorageException(message: 'Database not initialized');
    }
    return _database!;
  }

  @override
  Future<void> saveSecure(String key, String value) async {
    if (_isWeb) {
      _webSecureStorage[key] = value;
    } else {
      await _secureStorage?.write(key: key, value: value);
    }
  }

  @override
  Future<String?> getSecure(String key) async {
    if (_isWeb) {
      return _webSecureStorage[key];
    }
    return await _secureStorage?.read(key: key);
  }

  @override
  Future<void> deleteSecure(String key) async {
    if (_isWeb) {
      _webSecureStorage.remove(key);
    } else {
      await _secureStorage?.delete(key: key);
    }
  }

  @override
  Future<void> saveSettings(Map<String, dynamic> settings) async {
    if (_isWeb) {
      _webSettings.clear();
      _webSettings.addAll(settings);
      return;
    }
    final jsonData = jsonEncode(settings);
    await _db.insert('settings', {
      'id': 1,
      'data': jsonData,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<Map<String, dynamic>?> getSettings() async {
    if (_isWeb) {
      return _webSettings.isEmpty ? null : Map.from(_webSettings);
    }
    final results = await _db.query('settings', where: 'id = 1');
    if (results.isEmpty) return null;

    final jsonData = results.first['data'] as String;
    return jsonDecode(jsonData) as Map<String, dynamic>;
  }

  @override
  Future<int> saveTranscript(Map<String, dynamic> transcript) async {
    if (_isWeb) {
      final id = _webTranscripts.length + 1;
      _webTranscripts.add({
        'id': id,
        ...transcript,
        'created_at': DateTime.now().toIso8601String(),
      });
      return id;
    }
    return await _db.insert('transcripts', {
      ...transcript,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<List<Map<String, dynamic>>> getTranscripts() async {
    if (_isWeb) {
      return List.from(_webTranscripts.reversed);
    }
    return await _db.query('transcripts', orderBy: 'created_at DESC');
  }

  @override
  Future<void> deleteTranscript(int id) async {
    if (_isWeb) {
      _webTranscripts.removeWhere((t) => t['id'] == id);
      return;
    }
    await _db.delete('transcripts', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteOldTranscripts(int olderThanDays) async {
    if (_isWeb) {
      final cutoffDate = DateTime.now().subtract(Duration(days: olderThanDays));
      _webTranscripts.removeWhere((t) {
        final createdAt = DateTime.tryParse(t['created_at'] ?? '');
        return createdAt != null && createdAt.isBefore(cutoffDate);
      });
      return;
    }
    final cutoffDate = DateTime.now().subtract(Duration(days: olderThanDays));
    await _db.delete(
      'transcripts',
      where: 'created_at < ?',
      whereArgs: [cutoffDate.toIso8601String()],
    );
  }

  @override
  Future<int> saveEmergencyContact(Map<String, dynamic> contact) async {
    if (_isWeb) {
      final id = _webContacts.length + 1;
      _webContacts.add({
        'id': id,
        ...contact,
        'created_at': DateTime.now().toIso8601String(),
      });
      return id;
    }
    return await _db.insert('emergency_contacts', {
      ...contact,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  @override
  Future<List<Map<String, dynamic>>> getEmergencyContacts() async {
    if (_isWeb) {
      return List.from(_webContacts);
    }
    return await _db.query('emergency_contacts', orderBy: 'created_at ASC');
  }

  @override
  Future<void> updateEmergencyContact(
    int id,
    Map<String, dynamic> contact,
  ) async {
    if (_isWeb) {
      final index = _webContacts.indexWhere((c) => c['id'] == id);
      if (index != -1) {
        _webContacts[index] = {..._webContacts[index], ...contact};
      }
      return;
    }
    await _db.update(
      'emergency_contacts',
      contact,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> deleteEmergencyContact(int id) async {
    if (_isWeb) {
      _webContacts.removeWhere((c) => c['id'] == id);
      return;
    }
    await _db.delete('emergency_contacts', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> clearAllData() async {
    if (_isWeb) {
      _webSecureStorage.clear();
      _webSettings.clear();
      _webTranscripts.clear();
      _webContacts.clear();
      _webOnboardingComplete = false;
      return;
    }
    await _db.delete('transcripts');
    await _db.delete('emergency_contacts');
    await _db.delete('settings');
    await _secureStorage?.deleteAll();
  }

  @override
  Future<bool> isOnboardingComplete() async {
    final value = await getSecure('onboarding_complete');
    return value == 'true';
  }

  @override
  Future<void> setOnboardingComplete() async {
    await saveSecure('onboarding_complete', 'true');
  }
}

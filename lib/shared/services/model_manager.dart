import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

import '../../core/errors/exceptions.dart';

/// Model information for download and verification.
class ModelInfo {
  final String name;
  final String url;
  final String checksum;
  final String localPath;
  final int version;

  const ModelInfo({
    required this.name,
    required this.url,
    required this.checksum,
    required this.localPath,
    required this.version,
  });
}

/// Service for managing TFLite models.
///
/// Handles model downloading, verification, and loading with
/// fallback to bundled models.
abstract class ModelManager {
  /// Initializes the model manager.
  Future<void> init();

  /// Downloads a model from the specified URL.
  Future<String> downloadModel(ModelInfo info);

  /// Verifies model integrity using checksum.
  Future<bool> verifyModel(String path, String expectedChecksum);

  /// Gets the path to a model, downloading if necessary.
  Future<String> getModelPath(String modelName);

  /// Checks if a model is available locally.
  Future<bool> isModelAvailable(String modelName);

  /// Updates a model to a newer version.
  Future<void> updateModel(ModelInfo info);

  /// Deletes a local model.
  Future<void> deleteModel(String modelName);

  /// Gets all available models.
  Future<List<String>> getAvailableModels();
}

/// Implementation of [ModelManager].
class ModelManagerImpl implements ModelManager {
  static const String _modelsDir = 'models';

  // Bundled model assets
  static const Map<String, String> _bundledModels = {
    'ssd_mobilenet': 'assets/models/ssd_mobilenet.tflite',
    'yamnet': 'assets/models/yamnet.tflite',
    'coco_labels': 'assets/models/coco_labels.txt',
  };

  late Directory _modelsDirectory;

  @override
  Future<void> init() async {
    final appDir = await getApplicationDocumentsDirectory();
    _modelsDirectory = Directory('${appDir.path}/$_modelsDir');

    if (!await _modelsDirectory.exists()) {
      await _modelsDirectory.create(recursive: true);
    }
  }

  @override
  Future<String> downloadModel(ModelInfo info) async {
    try {
      final response = await http.get(Uri.parse(info.url));

      if (response.statusCode != 200) {
        throw ModelException(
          message: 'Failed to download model: HTTP ${response.statusCode}',
          code: 'DOWNLOAD_FAILED',
        );
      }

      final bytes = response.bodyBytes;

      // Verify checksum
      final actualChecksum = sha256.convert(bytes).toString();
      if (actualChecksum != info.checksum) {
        throw const ModelException(
          message: 'Model checksum verification failed',
          code: 'CHECKSUM_MISMATCH',
        );
      }

      // Save to local storage
      final localPath = '${_modelsDirectory.path}/${info.localPath}';
      final file = File(localPath);
      await file.writeAsBytes(bytes);

      return localPath;
    } catch (e) {
      if (e is ModelException) rethrow;
      throw ModelException(message: 'Error downloading model: $e');
    }
  }

  @override
  Future<bool> verifyModel(String path, String expectedChecksum) async {
    try {
      final file = File(path);
      if (!await file.exists()) return false;

      final bytes = await file.readAsBytes();
      final actualChecksum = sha256.convert(bytes).toString();

      return actualChecksum == expectedChecksum;
    } catch (e) {
      return false;
    }
  }

  @override
  Future<String> getModelPath(String modelName) async {
    // First check for downloaded model
    final downloadedPath = '${_modelsDirectory.path}/$modelName.tflite';
    if (await File(downloadedPath).exists()) {
      return downloadedPath;
    }

    // Fall back to bundled model
    if (_bundledModels.containsKey(modelName)) {
      return _bundledModels[modelName]!;
    }

    throw ModelException(
      message: 'Model not found: $modelName',
      code: 'MODEL_NOT_FOUND',
    );
  }

  @override
  Future<bool> isModelAvailable(String modelName) async {
    // Check downloaded models
    final downloadedPath = '${_modelsDirectory.path}/$modelName.tflite';
    if (await File(downloadedPath).exists()) {
      return true;
    }

    // Check bundled models
    return _bundledModels.containsKey(modelName);
  }

  @override
  Future<void> updateModel(ModelInfo info) async {
    // Download new version
    final newPath = await downloadModel(info);

    // Replace old model
    final oldPath = '${_modelsDirectory.path}/${info.name}.tflite';
    final oldFile = File(oldPath);

    if (await oldFile.exists()) {
      await oldFile.delete();
    }

    // Rename new model to standard name
    await File(newPath).rename(oldPath);
  }

  @override
  Future<void> deleteModel(String modelName) async {
    final path = '${_modelsDirectory.path}/$modelName.tflite';
    final file = File(path);

    if (await file.exists()) {
      await file.delete();
    }
  }

  @override
  Future<List<String>> getAvailableModels() async {
    final models = <String>[];

    // Add bundled models
    models.addAll(_bundledModels.keys);

    // Add downloaded models
    if (await _modelsDirectory.exists()) {
      final files = await _modelsDirectory.list().toList();
      for (final file in files) {
        if (file.path.endsWith('.tflite')) {
          final name = file.path.split('/').last.replaceAll('.tflite', '');
          if (!models.contains(name)) {
            models.add(name);
          }
        }
      }
    }

    return models;
  }

  /// Loads labels from a file (bundled or downloaded).
  Future<List<String>> loadLabels(String labelFileName) async {
    try {
      // Try bundled first
      if (_bundledModels.containsKey(labelFileName)) {
        final data = await rootBundle.loadString(
          _bundledModels[labelFileName]!,
        );
        return LineSplitter.split(data).toList();
      }

      // Try downloaded
      final path = '${_modelsDirectory.path}/$labelFileName';
      final file = File(path);
      if (await file.exists()) {
        final data = await file.readAsString();
        return LineSplitter.split(data).toList();
      }

      return [];
    } catch (e) {
      return [];
    }
  }
}

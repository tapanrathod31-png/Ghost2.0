import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureApiStore {
  static const String _apiKeyName = 'gemini_api_key';

  final FlutterSecureStorage _storage =
      const FlutterSecureStorage();

  Future<String?> readApiKey() {
    return _storage.read(key: _apiKeyName);
  }

  Future<void> saveApiKey(String key) async {
    final cleaned = key.trim();

    if (cleaned.length < 20 ||
        cleaned.length > 512 ||
        cleaned.contains(RegExp(r'\s'))) {
      throw const FormatException('Invalid API key format.');
    }

    await _storage.write(
      key: _apiKeyName,
      value: cleaned,
    );
  }

  Future<bool> importApiKeyFromTxt() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['txt'],
      withData: true,
    );

    if (result == null || result.files.isEmpty) {
      return false;
    }

    final file = result.files.first;
    final bytes = file.bytes;

    if (bytes == null || bytes.isEmpty || bytes.length > 16384) {
      throw const FormatException('Invalid or oversized key file.');
    }

    var key = utf8.decode(bytes).trim();

    if (key.startsWith('\uFEFF')) {
      key = key.substring(1).trim();
    }

    await saveApiKey(key);
    return true;
  }

  Future<void> deleteApiKey() {
    return _storage.delete(key: _apiKeyName);
  }

  Future<bool> hasApiKey() async {
    final key = await readApiKey();
    return key != null && key.isNotEmpty;
  }
}

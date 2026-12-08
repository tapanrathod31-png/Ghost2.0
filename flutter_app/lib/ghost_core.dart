import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'ghost_coordinator.dart';

class GhostCloudConfig {
  static const endpoint = String.fromEnvironment('GHOST_CLOUD_URL');
  static const token = String.fromEnvironment('GHOST_APP_TOKEN');
}

class GhostCloudEngine implements GhostAIEngine {
  final String engine;
  final String endpoint;
  final String token;

  GhostCloudEngine({
    required this.engine,
    this.endpoint = GhostCloudConfig.endpoint,
    this.token = GhostCloudConfig.token,
  });

  @override
  String get name => engine == 'ghost' ? 'Ghost' : engine == 'chatgpt' ? 'ChatGPT' : 'Gemini';

  @override
  bool get isConfigured =>
      endpoint.isNotEmpty && token.isNotEmpty;

  @override
  Future<bool> get isAvailable async => isConfigured;

  @override
  Future<String> sendMessage({
    required String message,
    required String systemPrompt,
    required String language,
    required GhostMode mode,
  }) async {
    if (!isConfigured) {
      throw Exception('Ghost Cloud authentication is not configured.');
    }

    final uri = Uri.parse(
      '${endpoint.replaceFirst(RegExp(r'/+$'), '')}/chat',
    );

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);

    try {
      final request = await client.postUrl(uri).timeout(
        const Duration(seconds: 20),
      );

      request.headers.contentType = ContentType.json;
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $token',
      );

      request.write(jsonEncode({
        'message': message,
        'systemPrompt': systemPrompt,
        'language': language.toLowerCase(),
        'mode': mode.name,
        'engine': engine,
      }));

      final response = await request.close().timeout(
        const Duration(seconds: 60),
      );

      final responseText = await response
          .transform(utf8.decoder)
          .join();

      final data = jsonDecode(responseText);

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        throw Exception(
          data is Map
              ? data['error']?.toString() ?? 'Cloud request failed.'
              : 'Cloud request failed.',
        );
      }

      if (data is! Map || data['answer'] == null) {
        throw Exception('Invalid Ghost Cloud response.');
      }

      return data['answer'].toString();
    } on TimeoutException {
      throw Exception('Ghost Cloud connection timed out.');
    } on SocketException {
      throw Exception('Internet connection unavailable.');
    } finally {
      client.close(force: true);
    }
  }
}

import 'ghost_coordinator.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'secure_api_store.dart';

class GeminiService {
  static const String model = 'gemini-3.8-flash';

  final SecureApiStore secureStore;
  final http.Client _client;

  GeminiService({
    required this.secureStore,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<String> sendMessage({
    required String message,
    required String systemPrompt,
    required String language,
    required String mode,
  }) async {
    final apiKey = await secureStore.readApiKey();

    if (apiKey == null || apiKey.isEmpty) {
      throw Exception(
        'Gemini API key is missing. Import your key in Settings.',
      );
    }

    if (message.trim().isEmpty) {
      throw Exception('Please enter a message.');
    }

    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$model:generateContent',
    );

    final instruction = '''
$systemPrompt

Selected language: $language
Conversation mode: $mode

Reply naturally in the selected language.
''';

    try {
      final response = await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': apiKey,
            },
            body: jsonEncode({
              'system_instruction': {
                'parts': [
                  {'text': instruction}
                ],
              },
              'contents': [
                {
                  'role': 'user',
                  'parts': [
                    {'text': message.trim()}
                  ],
                }
              ],
              'generationConfig': {
                'temperature': 0.7,
                'maxOutputTokens': 2048,
              },
            }),
          )
          .timeout(const Duration(seconds: 60));

      final dynamic decoded = jsonDecode(response.body);

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        final error = decoded is Map
            ? decoded['error']
            : null;

        final message = error is Map
            ? error['message']?.toString()
            : null;

        if (response.statusCode == 401 ||
            response.statusCode == 403) {
          throw Exception(
            'Gemini authentication failed. Check your API key and restrictions.',
          );
        }

        if (response.statusCode == 429) {
          throw Exception(
            'Gemini request limit reached. Try again later.',
          );
        }

        throw Exception(
          message ?? 'Gemini request failed (${response.statusCode}).',
        );
      }

      if (decoded is! Map) {
        throw Exception('Invalid Gemini response.');
      }

      final candidates = decoded['candidates'];

      if (candidates is! List || candidates.isEmpty) {
        throw Exception(
          'Gemini returned no answer. The response may have been blocked.',
        );
      }

      final candidate = candidates.first;

      if (candidate is! Map) {
        throw Exception('Invalid Gemini candidate.');
      }

      final content = candidate['content'];

      if (content is! Map) {
        throw Exception('Gemini response content is missing.');
      }

      final parts = content['parts'];

      if (parts is! List) {
        throw Exception('Gemini response text is missing.');
      }

      final answer = parts
          .whereType<Map>()
          .map((part) => part['text']?.toString() ?? '')
          .where((text) => text.isNotEmpty)
          .join('\n');

      if (answer.trim().isEmpty) {
        throw Exception('Gemini returned an empty answer.');
      }

      return answer.trim();
    } on TimeoutException {
      throw Exception('Gemini connection timed out.');
    } on SocketException {
      throw Exception('Internet connection unavailable.');
    } on FormatException {
      throw Exception('Gemini returned an invalid response.');
    } on http.ClientException {
      throw Exception('Could not connect to Gemini.');
    }
  }

  void dispose() {
    _client.close();
  }
}

class GeminiEngineAdapter implements GhostAIEngine {
  final GeminiService service;

  GeminiEngineAdapter({
    required this.service,
  });

  @override
  String get name => 'Gemini';

  // API key is checked securely when a request is sent.
  @override
  bool get isConfigured => true;

  @override
  Future<bool> get isAvailable => service.secureStore.hasApiKey();

  @override
  Future<String> sendMessage({
    required String message,
    required String systemPrompt,
    required String language,
    required GhostMode mode,
  }) {
    return service.sendMessage(
      message: message,
      systemPrompt: systemPrompt,
      language: language,
      mode: mode.name,
    );
  }
}

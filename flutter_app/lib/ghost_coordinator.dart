import 'ghost_persona.dart';

enum GhostEngine { auto, chatGPT, gemini }

enum GhostMode { friend, assistant }

abstract class GhostAIEngine {
  String get name;
  bool get isConfigured;

  Future<String> sendMessage({
    required String message,
    required String systemPrompt,
    required String language,
    required GhostMode mode,
  });
}

class GhostCoordinator {
  final GhostAIEngine? chatGPT;
  final GhostAIEngine? gemini;

  GhostCoordinator({
    this.chatGPT,
    this.gemini,
  });

  Future<String> sendMessage({
    required String message,
    required String language,
    required GhostMode mode,
    GhostEngine selectedEngine = GhostEngine.auto,
  }) async {
    if (message.trim().isEmpty) {
      return 'Please enter a message.';
    }

    final available = <GhostAIEngine>[
      if (chatGPT?.isConfigured == true) chatGPT!,
      if (gemini?.isConfigured == true) gemini!,
    ];

    if (available.isEmpty) {
      return 'Neither ChatGPT nor Gemini is connected yet.';
    }

    if (selectedEngine != GhostEngine.auto) {
      final selected = selectedEngine == GhostEngine.chatGPT
          ? chatGPT
          : gemini;

      if (selected == null || !selected.isConfigured) {
        return 'Selected AI engine is not configured.';
      }

      try {
        return await _ask(selected, message, language, mode);
      } catch (_) {
        return '${selected.name} connection failed.';
      }
    }

    for (final engine in available) {
      try {
        return await _ask(engine, message, language, mode);
      } catch (_) {
        continue;
      }
    }

    return 'Both AI engines failed. Please check your connections.';
  }

  Future<String> _ask(
    GhostAIEngine engine,
    String message,
    String language,
    GhostMode mode,
  ) {
    return engine.sendMessage(
      message: message.trim(),
      systemPrompt: GhostPersona.systemPrompt,
      language: language,
      mode: mode,
    );
  }
}

import 'ghost_persona.dart';

enum GhostEngine { auto, chatGPT, gemini }

enum GhostMode { friend, assistant }

abstract class GhostAIEngine {
  String get name;
  bool get isConfigured;

  Future<bool> get isAvailable async => isConfigured;

  Future<String> sendMessage({
    required String message,
    required String systemPrompt,
    required String language,
    required GhostMode mode,
  });
}

class GhostCoordinator {
  final GhostAIEngine? ghost;
  final GhostAIEngine? chatGPT;
  final GhostAIEngine? gemini;

  GhostCoordinator({
    this.ghost,
    this.chatGPT,
    this.gemini,
  });

  Future<bool> _available(GhostAIEngine? engine) async {
    if (engine == null) return false;

    try {
      return await engine.isAvailable;
    } catch (_) {
      return false;
    }
  }

  Future<GhostAIEngine?> _selectPrimary(
    GhostEngine selectedEngine,
  ) async {
    switch (selectedEngine) {
      case GhostEngine.gemini:
        return await _available(gemini) ? gemini : null;

      case GhostEngine.chatGPT:
        return await _available(chatGPT) ? chatGPT : null;

      case GhostEngine.auto:
        // Ghost is the main assistant.
        if (await _available(ghost)) return ghost;

        // Fallback only if Ghost is unavailable.
        if (await _available(gemini)) return gemini;
        if (await _available(chatGPT)) return chatGPT;

        return null;
    }
  }

  Future<String> sendMessage({
    required String message,
    required String language,
    required GhostMode mode,
    GhostEngine selectedEngine = GhostEngine.auto,
    Future<bool> Function(String question, String initialAnswer)?
        requestAdvisorPermission,
  }) async {
    if (message.trim().isEmpty) {
      return 'Please enter a message.';
    }

    final primary = await _selectPrimary(selectedEngine);

    if (primary == null) {
      if (selectedEngine == GhostEngine.gemini) {
        return 'Gemini is not ready. Please check your API key.';
      }

      if (selectedEngine == GhostEngine.chatGPT) {
        return 'ChatGPT connection is not configured.';
      }

      return 'No AI service is currently available.';
    }

    String firstAnswer;

    try {
      firstAnswer = await _ask(
        primary,
        message,
        language,
        mode,
        extraInstructions: '''
You are Ghost, the main assistant.

Answer the user's question yourself first.

For simple questions, answer directly.
Do not ask permission for ordinary questions.

If the question is genuinely difficult, requires independent
verification, or you cannot confidently solve it, include this
exact marker at the end of your response:

[[NEEDS_ADVICE]]

Do not include this marker for simple questions.
''',
      );
    } catch (_) {
      return 'Ghost could not connect to ${primary.name}.';
    }

    if (!_needsAdvice(firstAnswer)) {
      return firstAnswer.trim();
    }

    final initialAnswer =
        firstAnswer.replaceAll('[[NEEDS_ADVICE]]', '').trim();

    // Only Ghost can request the second-opinion process.
    if (!identical(primary, ghost)) {
      return initialAnswer;
    }

    if (requestAdvisorPermission == null) {
      return initialAnswer;
    }

    // Ask permission before sharing information with both AI services.
    final approved = await requestAdvisorPermission(
      message,
      initialAnswer,
    );

    if (!approved) return initialAnswer;

    // Ask Gemini and ChatGPT at the same time.
    final results = await Future.wait<String?>([
      _askAdvisor(
        chatGPT,
        primary,
        message,
        initialAnswer,
        language,
        mode,
      ),
      _askAdvisor(
        gemini,
        primary,
        message,
        initialAnswer,
        language,
        mode,
      ),
    ]);

    final opinions = <String>[];

    if (results[0] != null) {
      opinions.add('ChatGPT opinion:\n${results[0]}');
    }

    if (results[1] != null) {
      opinions.add('Gemini opinion:\n${results[1]}');
    }

    if (opinions.isEmpty) {
      return initialAnswer;
    }

    // Ghost reviews both opinions and writes the final answer.
    try {
      final finalAnswer = await _ask(
        primary,
        '''
Original question:
$message

Your initial answer:
$initialAnswer

Independent AI opinions:
${opinions.join('\n\n')}

Review both opinions critically.
Find mistakes, missing information and disagreements.
Do not blindly accept either opinion.
Give your own final answer in the selected language.
''',
        language,
        mode,
        extraInstructions: '''
You are Ghost.
You are responsible for the final answer.
Do not claim that an opinion is verified unless you have evidence.
''',
      );

      return finalAnswer.trim();
    } catch (_) {
      return initialAnswer;
    }
  }

  Future<String?> _askAdvisor(
    GhostAIEngine? advisor,
    GhostAIEngine primary,
    String question,
    String initialAnswer,
    String language,
    GhostMode mode,
  ) async {
    if (advisor == null || identical(advisor, primary)) {
      return null;
    }

    if (!await _available(advisor)) {
      return null;
    }

    try {
      return await _ask(
        advisor,
        '''
Original question:
$question

Ghost's initial answer:
$initialAnswer

Independently check the answer.
Identify possible mistakes, missing facts and uncertainty.
Give your own reasoned opinion.
''',
        language,
        mode,
      );
    } catch (_) {
      return null;
    }
  }

  bool _needsAdvice(String answer) {
    final text = answer.toLowerCase();

    return text.contains('[[needs_advice]]') ||
        text.contains('i am not sure') ||
        text.contains("i'm not sure") ||
        text.contains('not certain') ||
        text.contains('cannot verify') ||
        text.contains('मुझे निश्चित नहीं') ||
        text.contains('ખાતરી નથી');
  }

  Future<String> _ask(
    GhostAIEngine engine,
    String message,
    String language,
    GhostMode mode, {
    String extraInstructions = '',
  }) {
    return engine.sendMessage(
      message: message.trim(),
      systemPrompt:
          '${GhostPersona.systemPrompt}\n$extraInstructions',
      language: language,
      mode: mode,
    );
  }
}

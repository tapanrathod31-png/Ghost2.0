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
  final GhostAIEngine? ghost;
  final GhostAIEngine? chatGPT;
  final GhostAIEngine? gemini;

  GhostCoordinator({
    this.ghost,
    this.chatGPT,
    this.gemini,
  });

  Future<String> sendMessage({
    required String message,
    required String language,
    required GhostMode mode,
    GhostEngine selectedEngine = GhostEngine.auto,
    Future<bool> Function(String question, String initialAnswer)? requestAdvisorPermission,
  }) async {
    if (message.trim().isEmpty) {
      return 'Please enter a message.';
    }

    // Ghost is always the primary AI.
    if (ghost == null || !ghost!.isConfigured) {
      return 'Ghost main AI is not connected yet.';
    }

    try {
      final firstAnswer = await _ask(
        ghost!,
        message,
        language,
        mode,
        extraInstructions: '''
Answer independently first.
If you are uncertain, need verification, or lack
important information, include this exact marker:
[[NEEDS_ADVICE]]
Do not include the marker when you are confident.
''',
      );

      if (!_needsAdvice(firstAnswer)) {
        return firstAnswer.trim();
      }

      // Ask the user before sharing anything with advisors.
      final initialAnswer =
          firstAnswer.replaceAll('[[NEEDS_ADVICE]]', '').trim();

      if (requestAdvisorPermission == null) {
        return initialAnswer;
      }

      final approved =
          await requestAdvisorPermission(message, initialAnswer);

      if (!approved) {
        return initialAnswer;
      }

      // Ask available advisors only after explicit approval.
      final opinions = <String>[];

      for (final advisor in [chatGPT, gemini]) {
        if (advisor == null || !advisor.isConfigured) continue;

        try {
          final opinion = await _ask(
            advisor,
            '''
Original question:
$message

Ghost's initial answer:
${firstAnswer.replaceAll('[[NEEDS_ADVICE]]', '').trim()}

Please independently check the answer.
Point out mistakes, missing facts, or uncertainty.
''',
            language,
            mode,
          );

          opinions.add('${advisor.name}: $opinion');
        } catch (_) {
          // One unavailable advisor should not stop Ghost.
        }
      }

      if (opinions.isEmpty) {
        return firstAnswer
            .replaceAll('[[NEEDS_ADVICE]]', '')
            .trim();
      }

      // Ghost makes the final decision.
      final finalAnswer = await _ask(
        ghost!,
        '''
Original question:
$message

Your initial answer:
${firstAnswer.replaceAll('[[NEEDS_ADVICE]]', '').trim()}

Advisor opinions:
${opinions.join('\n\n')}

Review the opinions critically.
Resolve disagreements using sound reasoning.
Do not blindly accept either advisor.
Now write your own final answer in the selected language.
''',
        language,
        mode,
        extraInstructions:
            'You are the final decision maker. Give Ghost’s own answer.',
      );

      return finalAnswer.trim();
    } catch (_) {
      return 'Ghost could not connect. Please check the internet and AI service.';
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

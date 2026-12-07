enum GhostLearningTopic {
  python,
  dart,
  flutter,
  kotlin,
  javascript,
  html,
  css,
  git,
  backend,
  debugging,
  general,
}

enum GhostLessonType {
  explain,
  teach,
  reviewCode,
  debug,
  practice,
}

class GhostLesson {
  final String topic;
  final String question;
  final String explanation;
  final String example;
  final String source;
  final DateTime createdAt;
  final bool verified;

  const GhostLesson({
    required this.topic,
    required this.question,
    required this.explanation,
    this.example = '',
    required this.source,
    required this.createdAt,
    this.verified = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'topic': topic,
      'question': question,
      'explanation': explanation,
      'example': example,
      'source': source,
      'createdAt': createdAt.toIso8601String(),
      'verified': verified,
    };
  }

  factory GhostLesson.fromJson(Map<String, dynamic> json) {
    return GhostLesson(
      topic: json['topic']?.toString() ?? 'general',
      question: json['question']?.toString() ?? '',
      explanation: json['explanation']?.toString() ?? '',
      example: json['example']?.toString() ?? '',
      source: json['source']?.toString() ?? 'unknown',
      createdAt: DateTime.tryParse(
            json['createdAt']?.toString() ?? '',
          ) ??
          DateTime.now(),
      verified: json['verified'] == true,
    );
  }
}

class GhostLearning {
  String buildTeacherPrompt({
    required String question,
    required String language,
    required GhostLessonType lessonType,
    String code = '',
  }) {
    return '''
You are Ghost's coding teacher.

Teach Ghost programming concepts clearly.
Explain the reason behind every important suggestion.
Never invent APIs, packages, or code behavior.
When reviewing code, identify errors and explain safe fixes.
When uncertain, clearly say so.
Do not claim code was executed or tested unless it was.

Language: $language
Lesson type: ${lessonType.name}

Question:
$question

Code:
$code

Return:
1. Concept
2. Explanation
3. Example when useful
4. Common mistakes
5. How Ghost can verify the lesson
''';
  }

  GhostLesson saveLesson({
    required String topic,
    required String question,
    required String explanation,
    String example = '',
    required String source,
    bool verified = false,
  }) {
    return GhostLesson(
      topic: topic,
      question: question,
      explanation: explanation,
      example: example,
      source: source,
      createdAt: DateTime.now(),
      verified: verified,
    );
  }
}

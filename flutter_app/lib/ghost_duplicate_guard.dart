import 'dart:convert';

class GhostDuplicateGuard {
  final Duration window;
  final DateTime Function() clock;
  final Map<String, DateTime> _recent = {};

  GhostDuplicateGuard({
    this.window = const Duration(seconds: 8),
    DateTime Function()? clock,
  }) : clock = clock ?? DateTime.now;

  /// Returns true when this action was already recorded within the time window.
  /// A first occurrence is recorded and returns false.
  bool checkAndRecord({
    required String tool,
    required Map<String, Object?> arguments,
  }) {
    _removeExpired();

    final key = _fingerprint(tool, arguments);
    final now = clock();
    final previous = _recent[key];

    if (previous != null && now.difference(previous) < window) {
      return true;
    }

    _recent[key] = now;
    return false;
  }

  void clear() => _recent.clear();

  void _removeExpired() {
    final now = clock();
    _recent.removeWhere(
      (_, time) => now.difference(time) >= window,
    );
  }

  String _fingerprint(String tool, Map<String, Object?> arguments) {
    return '$tool:${jsonEncode(_normalize(arguments))}';
  }

  Object? _normalize(Object? value) {
    if (value is Map) {
      final keys = value.keys.map((key) => key.toString()).toList()..sort();
      return {
        for (final key in keys)
          key: _normalize(value[key]),
      };
    }

    if (value is List) {
      return value.map(_normalize).toList();
    }

    return value;
  }
}

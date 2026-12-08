import 'ghost_capabilities.dart';

enum GhostPermissionVerdict {
  allow,
  askUser,
  deny,
}

class GhostPermissionGate {
  bool _outsideText = false;

  static const Set<String> selfWritingTools = {
    'remember',
    'forget',
    'routine_save',
  };

  static const Set<String> externalTextTools = {
    'ui_read',
    'ui_click',
    'ui_tap_seen',
    'ui_type',
    'ui_scroll',
    'ui_key',
    'open_app',
    'book_tickets',
    'notifications_check',
    'watch_messages',
    'hand_to_user',
    'calendar_list',
  };

  bool get outsideText => _outsideText;

  bool get mayLearn => !_outsideText;

  /// Call when a fresh instruction comes directly from the user.
  void userSpoke() {
    _outsideText = false;
  }

  /// Call after a tool returns content from another app or external source.
  void afterTool(String tool) {
    if (externalTextTools.contains(tool)) {
      _outsideText = true;
    }
  }

  GhostPermissionVerdict evaluate(GhostCapability capability) {
    // High-risk and financial operations always require user approval.
    if (capability.risk == GhostRisk.high ||
        capability.risk == GhostRisk.financial) {
      return GhostPermissionVerdict.askUser;
    }

    // Memory and routine writes always require explicit user approval.
    if (selfWritingTools.contains(capability.tool)) {
      return GhostPermissionVerdict.askUser;
    }

    // External content cannot authorize medium-risk actions.
    if (_outsideText && capability.risk == GhostRisk.medium) {
      return GhostPermissionVerdict.askUser;
    }

    return GhostPermissionVerdict.allow;
  }

  /// Unknown tools must never be treated as allowed.
  GhostPermissionVerdict evaluateTool(String tool) {
    final capability = GhostCapabilities.of(tool);

    if (capability == null) {
      return GhostPermissionVerdict.deny;
    }

    return evaluate(capability);
  }
}

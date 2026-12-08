import 'package:flutter_test/flutter_test.dart';
import 'package:ghost_ai/ghost_capabilities.dart';
import 'package:ghost_ai/ghost_duplicate_guard.dart';
import 'package:ghost_ai/ghost_permission_gate.dart';

void main() {
  group('Ghost Capabilities', () {
    test('registered tools can be found', () {
      expect(GhostCapabilities.of('open_app'), isNotNull);
      expect(GhostCapabilities.of('whatsapp_send'), isNotNull);
    });

    test('unknown tools are not registered', () {
      expect(GhostCapabilities.of('unknown_tool'), isNull);
    });

    test('tool registry cannot be modified', () {
      expect(
        () => GhostCapabilities.tools.add('fake_tool'),
        throwsUnsupportedError,
      );
    });
  });

  group('Ghost Duplicate Guard', () {
    test('first action is accepted and duplicate is detected', () {
      final guard = GhostDuplicateGuard();

      expect(
        guard.checkAndRecord(
          tool: 'set_alarm',
          arguments: {'time': '07:00'},
        ),
        isFalse,
      );

      expect(
        guard.checkAndRecord(
          tool: 'set_alarm',
          arguments: {'time': '07:00'},
        ),
        isTrue,
      );
    });

    test('argument key order does not bypass duplicate detection', () {
      final guard = GhostDuplicateGuard();

      guard.checkAndRecord(
        tool: 'routine_run',
        arguments: {'name': 'morning', 'enabled': true},
      );

      expect(
        guard.checkAndRecord(
          tool: 'routine_run',
          arguments: {'enabled': true, 'name': 'morning'},
        ),
        isTrue,
      );
    });

    test('different arguments are treated as different actions', () {
      final guard = GhostDuplicateGuard();

      guard.checkAndRecord(
        tool: 'set_alarm',
        arguments: {'time': '07:00'},
      );

      expect(
        guard.checkAndRecord(
          tool: 'set_alarm',
          arguments: {'time': '08:00'},
        ),
        isFalse,
      );
    });

    test('expired duplicate can be accepted again', () {
      var now = DateTime(2026, 12, 8);
      final guard = GhostDuplicateGuard(
        window: const Duration(seconds: 8),
        clock: () => now,
      );

      guard.checkAndRecord(
        tool: 'set_timer',
        arguments: {'seconds': 30},
      );

      now = now.add(const Duration(seconds: 9));

      expect(
        guard.checkAndRecord(
          tool: 'set_timer',
          arguments: {'seconds': 30},
        ),
        isFalse,
      );
    });
  });

  group('Ghost Permission Gate', () {
    test('high-risk actions always ask user', () {
      final gate = GhostPermissionGate();

      expect(
        gate.evaluateTool('whatsapp_send'),
        GhostPermissionVerdict.askUser,
      );
    });

    test('financial actions always ask user', () {
      final gate = GhostPermissionGate();

      expect(
        gate.evaluateTool('book_tickets'),
        GhostPermissionVerdict.askUser,
      );
    });

    test('unknown tool is denied', () {
      final gate = GhostPermissionGate();

      expect(
        gate.evaluateTool('invented_action'),
        GhostPermissionVerdict.deny,
      );
    });

    test('memory always requires approval, even after a fresh user turn', () {
      final gate = GhostPermissionGate();

      expect(gate.mayLearn, isTrue);

      gate.afterTool('ui_read');

      expect(gate.outsideText, isTrue);
      expect(gate.mayLearn, isFalse);
      expect(
        gate.evaluateTool('remember'),
        GhostPermissionVerdict.askUser,
      );

      gate.userSpoke();

      expect(gate.outsideText, isFalse);
      expect(gate.mayLearn, isTrue);
      expect(
        gate.evaluateTool('remember'),
        GhostPermissionVerdict.askUser,
      );
    });

    test('external text requires approval for medium-risk actions', () {
      final gate = GhostPermissionGate();

      gate.afterTool('notifications_check');

      expect(
        gate.evaluateTool('reminder_cancel'),
        GhostPermissionVerdict.askUser,
      );
    });


    test('watched messages cannot authorize memory or routine changes', () {
      final gate = GhostPermissionGate();

      gate.afterTool('watch_messages');

      expect(gate.outsideText, isTrue);
      expect(gate.mayLearn, isFalse);

      expect(
        gate.evaluateTool('remember'),
        GhostPermissionVerdict.askUser,
      );

      expect(
        gate.evaluateTool('routine_save'),
        GhostPermissionVerdict.askUser,
      );

      expect(
        gate.evaluateTool('reminder_cancel'),
        GhostPermissionVerdict.askUser,
      );
    });

    test('sensitive actions require approval and user handover', () {
      final protectedTools = [
        'watch_messages',
        'ui_read',
        'notifications_check',
        'ui_click',
        'ui_type',
        'routine_run',
        'reminder_cancel',
        'calendar_list',
      ];

      for (final tool in protectedTools) {
        final capability = GhostCapabilities.of(tool)!;

        expect(capability.risk, GhostRisk.high, reason: tool);
        expect(capability.finish, GhostFinish.user, reason: tool);
        expect(
          GhostPermissionGate().evaluateTool(tool),
          GhostPermissionVerdict.askUser,
          reason: tool,
        );
      }
    });

    test('low-risk action is allowed on a clean turn', () {
      final gate = GhostPermissionGate();

      expect(
        gate.evaluateTool('set_timer'),
        GhostPermissionVerdict.allow,
      );
    });
  });
}

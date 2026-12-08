import 'package:flutter_test/flutter_test.dart';
import 'package:ghost_ai/ghost_action_gateway.dart';
import 'package:ghost_ai/ghost_capabilities.dart';
import 'package:ghost_ai/ghost_duplicate_guard.dart';
import 'package:ghost_ai/ghost_permission_gate.dart';

void main() {
  group('Ghost Action Gateway', () {
    test('unknown action is denied', () async {
      var approvalCalled = false;

      final gateway = GhostActionGateway(
        permissionGate: GhostPermissionGate(),
        duplicateGuard: GhostDuplicateGuard(),
        handlers: {},
      );

      final result = await gateway.execute(
        tool: 'unknown_action',
        arguments: {},
        requestApproval: (_) async {
          approvalCalled = true;
          return true;
        },
      );

      expect(result.success, isFalse);
      expect(result.message, 'Unknown action denied.');
      expect(approvalCalled, isFalse);
    });

    test('registered low-risk mock handler executes once', () async {
      var executions = 0;

      final gateway = GhostActionGateway(
        permissionGate: GhostPermissionGate(),
        duplicateGuard: GhostDuplicateGuard(),
        handlers: {
          'set_timer': (arguments) async {
            executions++;
            return 'Mock timer accepted.';
          },
        },
      );

      Future<bool> approve(GhostCapability capability) async => true;

      final first = await gateway.execute(
        tool: 'set_timer',
        arguments: {'seconds': 30},
        requestApproval: approve,
      );

      final second = await gateway.execute(
        tool: 'set_timer',
        arguments: {'seconds': 30},
        requestApproval: approve,
      );

      expect(first.success, isTrue);
      expect(first.message, 'Mock timer accepted.');
      expect(second.success, isFalse);
      expect(second.message, 'Duplicate action blocked.');
      expect(executions, 1);
    });

    test('high-risk user-handover action is never auto-executed', () async {
      var executions = 0;
      var approvalCalled = false;

      final gateway = GhostActionGateway(
        permissionGate: GhostPermissionGate(),
        duplicateGuard: GhostDuplicateGuard(),
        handlers: {
          'whatsapp_send': (arguments) async {
            executions++;
            return 'Should never run.';
          },
        },
      );

      final result = await gateway.execute(
        tool: 'whatsapp_send',
        arguments: {'message': 'Test'},
        requestApproval: (_) async {
          approvalCalled = true;
          return true;
        },
      );

      expect(approvalCalled, isTrue);
      expect(result.success, isFalse);
      expect(result.message, 'Review and tap Send yourself.');
      expect(executions, 0);
    });

    test('device control requires approval and user handover', () async {
      var executions = 0;

      final capability = GhostCapabilities.of('device_control');

      expect(capability, isNotNull);
      expect(capability!.risk, GhostRisk.high);
      expect(capability.finish, GhostFinish.user);

      final gateway = GhostActionGateway(
        permissionGate: GhostPermissionGate(),
        duplicateGuard: GhostDuplicateGuard(),
        handlers: {
          'device_control': (arguments) async {
            executions++;
            return 'Unexpected execution.';
          },
        },
      );

      final result = await gateway.execute(
        tool: 'device_control',
        arguments: {'setting': 'example'},
        requestApproval: (_) async => true,
      );

      expect(result.success, isFalse);
      expect(executions, 0);
    });

    test('denied approval prevents high-risk action', () async {
      var executions = 0;

      final gateway = GhostActionGateway(
        permissionGate: GhostPermissionGate(),
        duplicateGuard: GhostDuplicateGuard(),
        handlers: {
          'call_contact': (arguments) async {
            executions++;
            return 'Unexpected execution.';
          },
        },
      );

      final result = await gateway.execute(
        tool: 'call_contact',
        arguments: {'contact': 'Test'},
        requestApproval: (_) async => false,
      );

      expect(result.success, isFalse);
      expect(result.message, 'User did not approve this action.');
      expect(executions, 0);
    });

    test('missing handler does not execute an action', () async {
      final gateway = GhostActionGateway(
        permissionGate: GhostPermissionGate(),
        duplicateGuard: GhostDuplicateGuard(),
        handlers: {},
      );

      final result = await gateway.execute(
        tool: 'set_timer',
        arguments: {'seconds': 10},
        requestApproval: (_) async => true,
      );

      expect(result.success, isFalse);
      expect(result.message, 'No approved handler is registered.');
    });
  });
}

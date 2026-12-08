import 'ghost_capabilities.dart';
import 'ghost_permission_gate.dart';
import 'ghost_duplicate_guard.dart';

typedef GhostActionHandler = Future<String> Function(
  Map<String, Object?> arguments,
);

typedef GhostApproval = Future<bool> Function(
  GhostCapability capability,
);

class GhostActionResult {
  final bool success;
  final String message;

  const GhostActionResult({
    required this.success,
    required this.message,
  });
}

class GhostActionGateway {
  final GhostPermissionGate permissionGate;
  final GhostDuplicateGuard duplicateGuard;
  final Map<String, GhostActionHandler> handlers;

  GhostActionGateway({
    required this.permissionGate,
    required this.duplicateGuard,
    required this.handlers,
  });

  Future<GhostActionResult> execute({
    required String tool,
    required Map<String, Object?> arguments,
    required GhostApproval requestApproval,
  }) async {
    final capability = GhostCapabilities.of(tool);

    if (capability == null) {
      return const GhostActionResult(
        success: false,
        message: 'Unknown action denied.',
      );
    }

    final verdict = permissionGate.evaluate(capability);

    if (verdict == GhostPermissionVerdict.deny) {
      return const GhostActionResult(
        success: false,
        message: 'Permission gate denied this action.',
      );
    }

    if (verdict == GhostPermissionVerdict.askUser) {
      final approved = await requestApproval(capability);

      if (!approved) {
        return const GhostActionResult(
          success: false,
          message: 'User did not approve this action.',
        );
      }
    }

    if (capability.finish == GhostFinish.user) {
      return GhostActionResult(
        success: false,
        message: capability.handover.isEmpty
            ? 'Please complete this action yourself.'
            : capability.handover,
      );
    }

    final handler = handlers[tool];

    if (handler == null) {
      return const GhostActionResult(
        success: false,
        message: 'No approved handler is registered.',
      );
    }

    if (duplicateGuard.checkAndRecord(
      tool: tool,
      arguments: arguments,
    )) {
      return const GhostActionResult(
        success: false,
        message: 'Duplicate action blocked.',
      );
    }

    try {
      final result = await handler(arguments);
      permissionGate.afterTool(tool);

      return GhostActionResult(
        success: true,
        message: result,
      );
    } catch (_) {
      return const GhostActionResult(
        success: false,
        message: 'Action handler failed.',
      );
    }
  }
}

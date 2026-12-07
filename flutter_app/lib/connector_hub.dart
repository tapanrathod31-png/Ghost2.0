import 'integration_models.dart';
import 'secure_api_store.dart';

class ConnectorHub {
  final SecureApiStore secureApiStore;
  final bool cloudConfigured;

  ConnectorHub({
    required this.secureApiStore,
    required this.cloudConfigured,
  });

  Future<List<IntegrationItem>> inspect() async {
    final hasGeminiKey = await secureApiStore.hasApiKey();

    return [
      IntegrationItem(
        id: 'ghost_cloud',
        name: 'Ghost Cloud Backend',
        description: 'Primary Ghost AI connection',
        status: cloudConfigured
            ? IntegrationStatus.unverified
            : IntegrationStatus.missing,
        detail: cloudConfigured
            ? 'URL and token supplied; live backend test pending'
            : 'Cloud URL or authentication token missing',
      ),
      const IntegrationItem(
        id: 'chatgpt',
        name: 'ChatGPT Advisor',
        description: 'Optional AI advisor',
        status: IntegrationStatus.unverified,
        detail: 'Provider-specific connection has not been verified',
      ),
      IntegrationItem(
        id: 'gemini',
        name: 'Gemini AI',
        description: 'AI engine and advisor',
        status: hasGeminiKey
            ? IntegrationStatus.unverified
            : IntegrationStatus.missing,
        detail: hasGeminiKey
            ? 'API key stored; live Gemini request test pending'
            : 'Gemini API key not imported',
      ),
      const IntegrationItem(
        id: 'github_actions',
        name: 'GitHub Actions',
        description: 'Cloud APK build workflow',
        status: IntegrationStatus.configured,
        detail: 'Build workflow exists; app connector is not integrated',
      ),
      const IntegrationItem(
        id: 'codecov',
        name: 'CodeCov',
        description: 'Code coverage reporting',
        status: IntegrationStatus.missing,
        detail: 'Not connected or configured',
      ),
      const IntegrationItem(
        id: 'voice',
        name: 'Voice System',
        description: 'Speech recognition and voice output',
        status: IntegrationStatus.planned,
        detail: 'Speech services and voice controls not implemented',
      ),
      const IntegrationItem(
        id: 'guardian',
        name: 'Guardian Settings',
        description: 'Permission and safety controls',
        status: IntegrationStatus.planned,
        detail: 'Future feature; not implemented yet',
      ),
      const IntegrationItem(
        id: 'phone',
        name: 'Phone Features',
        description: 'Permission-controlled device features',
        status: IntegrationStatus.planned,
        detail: 'Not implemented; each device capability needs permission',
      ),
      const IntegrationItem(
        id: 'avatar',
        name: '3D Ghost Avatar',
        description: 'Hologram experience',
        status: IntegrationStatus.planned,
        detail: 'Real 3D avatar integration pending',
      ),
      const IntegrationItem(
        id: 'desktop_app',
        name: 'Ghost Windows Desktop',
        description: 'Install Ghost on a laptop',
        status: IntegrationStatus.planned,
        detail: 'Desktop application not built yet',
      ),
      const IntegrationItem(
        id: 'device_pairing',
        name: 'Secure Device Pairing',
        description: 'Link phone and laptop',
        status: IntegrationStatus.planned,
        detail: 'Secure QR or one-time pairing is not implemented',
      ),
      const IntegrationItem(
        id: 'chat_sync',
        name: 'Cross-device Chat Sync',
        description: 'Continue chats across devices',
        status: IntegrationStatus.planned,
        detail: 'Account-based chat sync is not implemented',
      ),
      const IntegrationItem(
        id: 'file_sharing',
        name: 'Device File Sharing',
        description: 'Permission-controlled file transfer',
        status: IntegrationStatus.planned,
        detail: 'Not implemented; file access must be approved',
      ),
      const IntegrationItem(
        id: 'remote_control',
        name: 'Remote Device Control',
        description: 'Optional laptop control',
        status: IntegrationStatus.planned,
        detail: 'Not implemented; would require separate explicit permission',
      ),
    ];
  }
}

import 'package:material_ui/material_ui.dart';
import 'ghost_coordinator.dart';
import 'ghost_core.dart';
import 'gemini_service.dart';
import 'secure_api_store.dart';
import 'ghost_house_screen.dart';
import 'integration_gate.dart';

void main() {
  runApp(const GhostAIApp());

}

class GhostAIApp extends StatelessWidget {
  const GhostAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Ghost AI',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF050B18),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00E5FF),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const GhostHomePage(),
    );
  }
}

class GhostHomePage extends StatefulWidget {
  const GhostHomePage({super.key});

  @override
  State<GhostHomePage> createState() => _GhostHomePageState();
}

class _GhostHomePageState extends State<GhostHomePage> {
  String engine = 'Auto';
  String mode = 'Friend';
  String language = 'Gujarati';
  String voice = 'Natural Gujarati';
  bool sending = false;
  final List<String> chatHistory = [];

  final SecureApiStore secureApiStore = SecureApiStore();

  late final GeminiService geminiService =
      GeminiService(secureStore: secureApiStore);

  late final GhostCoordinator ghostCoordinator = GhostCoordinator(
    ghost: GhostCloudEngine(engine: 'ghost'),
    chatGPT: GhostCloudEngine(engine: 'chatgpt'),
    gemini: GeminiEngineAdapter(service: geminiService),
  );


  Future<void> _openSettings() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Gemini Settings'),
        content: const Text(
          'Import your Gemini API key from a TXT file. '
          'The key will be stored securely on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.pop(dialogContext);
              try {
                final imported =
                    await secureApiStore.importApiKeyFromTxt();
                if (!mounted) return;
                showInfo(
                  imported
                      ? 'Gemini API key saved securely.'
                      : 'API key import cancelled.',
                );
              } catch (_) {
                if (!mounted) return;
                showInfo('API key import failed. Check the TXT file.');
              }
            },
            child: const Text('Import API Key'),
          ),
        ],
      ),
    );
  }


  Future<bool> _requestAdvisorPermission(
    String question,
    String initialAnswer,
  ) async {
    if (!mounted) return false;

    final approved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ghost needs a second opinion'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Ghost wants to share the following information '
                'with its configured Gemini and ChatGPT advisors.',
              ),
              const SizedBox(height: 14),
              const Text(
                'Your question',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 5),
              SelectableText(question),
              const SizedBox(height: 14),
              const Text(
                'Ghost initial answer',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 5),
              SelectableText(initialAnswer),
              const SizedBox(height: 14),
              const Text(
                'Nothing will be shared unless you select Allow once.',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Allow once'),
          ),
        ],
      ),
    );

    return approved == true;
  }

  Future<void> sendGhostMessage() async {
    final message = messageController.text.trim();
    if (message.isEmpty || sending) return;

    final selectedEngine = engine == 'ChatGPT'
        ? GhostEngine.chatGPT
        : engine == 'Gemini'
            ? GhostEngine.gemini
            : GhostEngine.auto;

    setState(() {
      sending = true;
      chatHistory.add('You: $message');
      messageController.clear();
    });

    try {
      final answer = await ghostCoordinator.sendMessage(
        message: message,
        language: language,
        mode: mode == 'Assistant'
            ? GhostMode.assistant
            : GhostMode.friend,
        selectedEngine: selectedEngine,
        requestAdvisorPermission: _requestAdvisorPermission,
      );

      if (!mounted) return;
      setState(() => chatHistory.add('Ghost: $answer'));
    } catch (error) {
      if (!mounted) return;
      setState(() {
        chatHistory.add('Ghost: Connection error — $error');
      });
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  final TextEditingController messageController =
      TextEditingController();

  @override
  void dispose() {
    messageController.dispose();
    geminiService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF091426),
        title: const Text(
          'GHOST AI',
          style: TextStyle(
            color: Color(0xFF00E5FF),
            fontWeight: FontWeight.bold,
            letterSpacing: 3,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            tooltip: 'Ghost Virtual Home',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const GhostHouseScreen(),
                ),
              );
            },
            icon: const Icon(Icons.home_outlined),
          ),
          IconButton(
            tooltip: 'Integration Gate',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => IntegrationGatePage(
                    secureApiStore: secureApiStore,
                    cloudConfigured:
                        GhostCloudConfig.endpoint.isNotEmpty &&
                        GhostCloudConfig.token.isNotEmpty,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.hub_outlined),
          ),
          IconButton(
            onPressed: _openSettings,
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            children: [
              const SizedBox(height: 12),
              const Text(
                'જય શ્રી કૃષ્ણ',
                style: TextStyle(
                  fontSize: 24,
                  color: Color(0xFF00E5FF),
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 22),

              Container(
                width: 210,
                height: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [
                      Color(0x6633EFFF),
                      Color(0x2200AACC),
                      Color(0x00050B18),
                    ],
                  ),
                  border: Border.all(
                    color: const Color(0xFF00E5FF),
                    width: 2,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x5500E5FF),
                      blurRadius: 45,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.face,
                  size: 125,
                  color: Color(0xFF72F5FF),
                ),
              ),

              const SizedBox(height: 16),
              const Text(
                'Soft & Gentle • Avatar 10',
                style: TextStyle(
                  color: Color(0xFF00E5FF),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Your Friend. Your Personal Assistant.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),

              const SizedBox(height: 28),
              sectionTitle('CHOOSE YOUR MODE'),

              Row(
                children: [
                  Expanded(
                    child: modeButton(
                      'Friend',
                      Icons.favorite_outline,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: modeButton(
                      'Assistant',
                      Icons.assistant,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),
              sectionTitle('AI BRAIN'),

              selector(
                'AI engine',
                engine,
                ['Auto', 'ChatGPT', 'Gemini'],
                (value) => setState(() => engine = value),
              ),

              const SizedBox(height: 22),
              sectionTitle('VOICE SETTINGS'),

              selector(
                'Language',
                language,
                ['Gujarati', 'Hindi', 'English'],
                (value) => setState(() => language = value),
              ),

              const SizedBox(height: 14),
              selector(
                'Female voice',
                voice,
                ['Natural Gujarati', 'Cute & Soft Gujarati'],
                (value) => setState(() => voice = value),
              ),

              const SizedBox(height: 25),
              sectionTitle('GHOST STATUS'),

              statusCard(
                Icons.cloud_outlined,
                'AI CONNECTION',
                'ChatGPT and Gemini setup pending',
              ),

              const SizedBox(height: 12),
              statusCard(
                Icons.mic_none,
                'VOICE SYSTEM',
                'Microphone integration pending',
              ),

              const SizedBox(height: 12),
              statusCard(
                Icons.shield_outlined,
                'GUARDIAN SETTINGS',
                'Available in a future update',
              ),

              const SizedBox(height: 25),
              sectionTitle('TALK TO GHOST'),

              TextField(
                controller: messageController,
                decoration: InputDecoration(
                  hintText: 'Type a message to Ghost...',
                  filled: true,
                  fillColor: const Color(0xFF10243A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  suffixIcon: IconButton(
                    onPressed: sending ? null : sendGhostMessage,
                    icon: const Icon(
                      Icons.send,
                      color: Color(0xFF00E5FF),
                    ),
                  ),
                ),
              ),

              if (chatHistory.isNotEmpty) ...[
                const SizedBox(height: 16),
                ...chatHistory.map(
                  (entry) => Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10243A),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      entry,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
              if (sending)
                const Padding(
                  padding: EdgeInsets.all(8),
                  child: CircularProgressIndicator(),
                ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.mic),
                  label: const Text('VOICE CONNECTION PENDING'),
                ),
              ),

              const SizedBox(height: 18),
              const Text(
                'Current build: Text chat integration implemented. '
                'Cloud authentication is pending. Voice, '
                'phone control and 3D hologram are future steps.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          title,
          style: const TextStyle(
            color: Color(0xFF00E5FF),
            fontWeight: FontWeight.bold,
            letterSpacing: 1.4,
          ),
        ),
      ),
    );
  }

  Widget modeButton(String name, IconData icon) {
    final selected = mode == name;

    return FilledButton.tonal(
      onPressed: () => setState(() => mode = name),
      style: FilledButton.styleFrom(
        backgroundColor: selected
            ? const Color(0xFF07566B)
            : const Color(0xFF10243A),
        padding: const EdgeInsets.symmetric(vertical: 17),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: selected
                ? const Color(0xFF00E5FF)
                : Colors.white24,
          ),
        ),
      ),
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFF00E5FF)),
          const SizedBox(height: 5),
          Text(name),
        ],
      ),
    );
  }

  Widget selector(
    String title,
    String selected,
    List<String> options,
    ValueChanged<String> onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(color: Colors.white70)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: selected,
          dropdownColor: const Color(0xFF10243A),
          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFF10243A),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          items: options.map((item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(item),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ],
    );
  }

  Widget statusCard(
    IconData icon,
    String title,
    String description,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: const Color(0xFF10243A),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF087D96)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF00E5FF), size: 27),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Color(0xFF00E5FF),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void showInfo(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

}

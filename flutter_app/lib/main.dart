import 'package:material_ui/material_ui.dart';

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
  String language = 'Gujarati';
  String voice = 'Natural Gujarati';
  bool hologramActive = false;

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
            onPressed: () {},
            icon: const Icon(Icons.settings),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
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
              const SizedBox(height: 25),

              GestureDetector(
                onTap: () {
                  setState(() {
                    hologramActive = !hologramActive;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 500),
                  width: 230,
                  height: 270,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: const Color(0xFF00E5FF),
                      width: 2,
                    ),
                    gradient: const RadialGradient(
                      colors: [
                        Color(0x5533EFFF),
                        Color(0x2200AACC),
                        Color(0x00050B18),
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF00E5FF).withValues(
                          alpha: hologramActive ? 0.65 : 0.25,
                        ),
                        blurRadius: hologramActive ? 65 : 35,
                        spreadRadius: hologramActive ? 12 : 4,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.face,
                      size: 145,
                      color: Color(0xFF72F5FF),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),
              const Text(
                'Soft & Gentle • Avatar 10',
                style: TextStyle(
                  color: Color(0xFF00E5FF),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Hello, I am Ghost AI',
                style: TextStyle(fontSize: 20),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your intelligent holographic assistant',
                style: TextStyle(color: Colors.white60),
              ),

              const SizedBox(height: 25),
              _selector(
                'Conversation language',
                language,
                ['Gujarati', 'Hindi', 'English'],
                (value) => setState(() => language = value),
              ),
              const SizedBox(height: 16),
              _selector(
                'Gujarati female voice preference',
                voice,
                ['Natural Gujarati', 'Cute & Soft Gujarati'],
                (value) => setState(() => voice = value),
              ),

              const SizedBox(height: 25),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFF10243A),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF00AFCB)),
                ),
                child: const Column(
                  children: [
                    Text(
                      'VOICE STATUS',
                      style: TextStyle(
                        color: Color(0xFF00E5FF),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text('READY • Gemini connection pending'),
                    SizedBox(height: 6),
                    Text(
                      'Listening / Thinking / Speaking',
                      style: TextStyle(color: Colors.white54),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: FilledButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.mic),
                  label: const Text('GEMINI LIVE – NOT CONNECTED'),
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'Interface preview only. Microphone, Gemini Live, '
                'real 3D animation and background voice are not '
                'connected yet.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _selector(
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
          items: options.map((option) {
            return DropdownMenuItem<String>(
              value: option,
              child: Text(option),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ],
    );
  }
}

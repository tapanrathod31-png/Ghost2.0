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

class GhostHomePage extends StatelessWidget {
  const GhostHomePage({super.key});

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
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: const Color(0xFF00E5FF),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00E5FF).withValues(alpha: 0.3),
                    blurRadius: 35,
                    spreadRadius: 8,
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome,
                size: 85,
                color: Color(0xFF00E5FF),
              ),
            ),
            const SizedBox(height: 35),
            const Text(
              'જય શ્રી કૃષ્ણ',
              style: TextStyle(
                fontSize: 25,
                color: Color(0xFF00E5FF),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Hello, I am Ghost AI',
              style: TextStyle(fontSize: 20),
            ),
            const SizedBox(height: 8),
            const Text(
              'Your intelligent holographic assistant',
              style: TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 35),
            const Text(
              'તમારી સેવા માટે તૈયાર છું',
              style: TextStyle(
                color: Color(0xFF00E5FF),
                fontSize: 17,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

class GhostHouseScreen extends StatefulWidget {
  const GhostHouseScreen({super.key});

  @override
  State<GhostHouseScreen> createState() => _GhostHouseScreenState();
}

class _GhostHouseScreenState extends State<GhostHouseScreen> {
  int selectedRoom = 0;

  static const Color cyan = Color(0xFF00E5FF);
  static const Color background = Color(0xFF050B18);

  final List<_RoomInfo> rooms = const [
    _RoomInfo(
      name: 'Hall',
      subtitle: 'Living room',
      icon: Icons.weekend_outlined,
      description: 'Your home living space',
      items: ['Sofa set', 'Television', 'Centre table', 'Decorative lights'],
    ),
    _RoomInfo(
      name: 'Bedroom',
      subtitle: 'Rest area',
      icon: Icons.bed_outlined,
      description: 'Ghost’s personal bedroom',
      items: ['Bed', 'Dressing mirror', 'Wooden wardrobe', 'Bedside table'],
    ),
    _RoomInfo(
      name: 'Computer Room',
      subtitle: 'Workspace',
      icon: Icons.computer_outlined,
      description: 'Ghost’s computer workspace',
      items: ['Computer desk', 'Monitors', 'Chair', 'Storage shelves'],
    ),
    _RoomInfo(
      name: 'Bathroom',
      subtitle: 'Wash area',
      icon: Icons.shower_outlined,
      description: 'Private bathroom',
      items: ['Shower', 'Washbasin', 'Mirror', 'Storage cabinet'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final isCamera = selectedRoom == 4;
    final room = isCamera ? null : rooms[selectedRoom];

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: const Color(0xFF091426),
        title: const Text(
          'GHOST VIRTUAL HOME',
          style: TextStyle(
            color: cyan,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.2,
            fontSize: 17,
          ),
        ),
        iconTheme: const IconThemeData(color: cyan),
      ),
      body: SafeArea(
        child: isCamera ? _cameraPlaceholder() : _roomView(room!),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF091426),
        indicatorColor: const Color(0xFF07566B),
        selectedIndex: selectedRoom,
        onDestinationSelected: (index) {
          setState(() => selectedRoom = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.weekend_outlined),
            selectedIcon: Icon(Icons.weekend),
            label: 'Hall',
          ),
          NavigationDestination(
            icon: Icon(Icons.bed_outlined),
            selectedIcon: Icon(Icons.bed),
            label: 'Bedroom',
          ),
          NavigationDestination(
            icon: Icon(Icons.computer_outlined),
            selectedIcon: Icon(Icons.computer),
            label: 'Computer',
          ),
          NavigationDestination(
            icon: Icon(Icons.shower_outlined),
            selectedIcon: Icon(Icons.shower),
            label: 'Bathroom',
          ),
          NavigationDestination(
            icon: Icon(Icons.videocam_outlined),
            selectedIcon: Icon(Icons.videocam),
            label: 'Camera',
          ),
        ],
      ),
    );
  }

  Widget _roomView(_RoomInfo room) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'WELCOME HOME',
            style: TextStyle(
              color: Colors.white70,
              letterSpacing: 2,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            room.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            room.subtitle,
            style: const TextStyle(color: cyan),
          ),
          const SizedBox(height: 20),
          Container(
            height: 230,
            width: double.infinity,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF183B55),
                  Color(0xFF10243A),
                  Color(0xFF091426),
                ],
              ),
              border: Border.all(color: const Color(0xFF087D96)),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: 18,
                  right: 18,
                  child: Icon(
                    Icons.light,
                    color: Colors.amber.shade200,
                    size: 28,
                  ),
                ),
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(room.icon, size: 92, color: cyan),
                      const SizedBox(height: 12),
                      Text(
                        room.description,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Room preview — 3D scene coming next',
                        style: TextStyle(
                          color: Colors.white60,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'ROOM FURNITURE',
            style: TextStyle(
              color: cyan,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          ...room.items.map(
            (item) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFF10243A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF17465D)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline, color: cyan),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item,
                      style: const TextStyle(color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Ghost character model and room movement will be added '
            'after the 3D engine integration.',
            style: TextStyle(color: Colors.white60, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _cameraPlaceholder() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.videocam_outlined,
              color: cyan,
              size: 76,
            ),
            const SizedBox(height: 18),
            const Text(
              'GHOST PHONE CAMERA',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Live camera preview is not connected yet. '
              'We will add Android camera permission, front/back '
              'camera selection and a Stop Camera control next.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, height: 1.5),
            ),
            const SizedBox(height: 16),
            const Text(
              'Camera is currently OFF.',
              style: TextStyle(color: cyan),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoomInfo {
  final String name;
  final String subtitle;
  final IconData icon;
  final String description;
  final List<String> items;

  const _RoomInfo({
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.description,
    required this.items,
  });
}

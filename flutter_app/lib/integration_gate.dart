import 'package:material_ui/material_ui.dart';

import 'connector_hub.dart';
import 'integration_models.dart';
import 'secure_api_store.dart';

class IntegrationGatePage extends StatefulWidget {
  final SecureApiStore secureApiStore;
  final bool cloudConfigured;

  const IntegrationGatePage({
    super.key,
    required this.secureApiStore,
    required this.cloudConfigured,
  });

  @override
  State<IntegrationGatePage> createState() =>
      _IntegrationGatePageState();
}

class _IntegrationGatePageState extends State<IntegrationGatePage> {
  late final ConnectorHub hub;
  late Future<List<IntegrationItem>> itemsFuture;

  @override
  void initState() {
    super.initState();
    hub = ConnectorHub(
      secureApiStore: widget.secureApiStore,
      cloudConfigured: widget.cloudConfigured,
    );
    itemsFuture = hub.inspect();
  }

  void refresh() {
    setState(() {
      itemsFuture = hub.inspect();
    });
  }

  Color statusColor(IntegrationStatus status) {
    switch (status) {
      case IntegrationStatus.configured:
        return Colors.greenAccent;
      case IntegrationStatus.unverified:
        return Colors.amberAccent;
      case IntegrationStatus.missing:
        return Colors.orangeAccent;
      case IntegrationStatus.planned:
        return Colors.blueGrey;
    }
  }

  String statusText(IntegrationStatus status) {
    switch (status) {
      case IntegrationStatus.configured:
        return 'CONFIGURED';
      case IntegrationStatus.unverified:
        return 'UNVERIFIED · TEST PENDING';
      case IntegrationStatus.missing:
        return 'MISSING';
      case IntegrationStatus.planned:
        return 'PLANNED';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050B18),
      appBar: AppBar(
        title: const Text('INTEGRATION GATE'),
        backgroundColor: const Color(0xFF091426),
        actions: [
          IconButton(
            tooltip: 'Refresh status',
            onPressed: refresh,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<IntegrationItem>>(
        future: itemsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Could not inspect integrations.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: refresh,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final items = snapshot.data!;
          int count(IntegrationStatus status) =>
              items.where((item) => item.status == status).length;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                color: const Color(0xFF10243A),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'GHOST CONNECTOR HUB',
                        style: TextStyle(
                          color: Color(0xFF00E5FF),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        '${items.length} integrations registered',
                        style: const TextStyle(fontSize: 18),
                      ),
                      const SizedBox(height: 12),
                      Text('Configured: ${count(IntegrationStatus.configured)}'),
                      Text('Unverified: ${count(IntegrationStatus.unverified)}'),
                      Text('Missing: ${count(IntegrationStatus.missing)}'),
                      Text('Planned: ${count(IntegrationStatus.planned)}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'ALL INTEGRATIONS',
                style: TextStyle(
                  color: Color(0xFF00E5FF),
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              for (final item in items)
                Card(
                  color: const Color(0xFF10243A),
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Icon(
                      Icons.extension_outlined,
                      color: statusColor(item.status),
                      size: 28,
                    ),
                    title: Text(item.name),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.description),
                          const SizedBox(height: 5),
                          Text(
                            item.detail,
                            style: const TextStyle(
                              color: Colors.white70,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            statusText(item.status),
                            style: TextStyle(
                              color: statusColor(item.status),
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    isThreeLine: true,
                  ),
                ),
              const SizedBox(height: 12),
              const Text(
                'Configured does not mean connected. '
                'Unverified services need live tests. '
                'Planned features are not implemented yet. '
                'Device access requires explicit permission.',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 12,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

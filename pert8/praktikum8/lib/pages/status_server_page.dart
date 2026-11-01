import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../services/health_service.dart';

class StatusServerPage extends StatefulWidget {
  const StatusServerPage({super.key});

  @override
  State<StatusServerPage> createState() => _StatusServerPageState();
}

class _StatusServerPageState extends State<StatusServerPage> {
  late Future<StatusServer> _future;

  @override
  void initState() {
    super.initState();
    _future = cekServer();
  }

  void _periksaLagi() {
    setState(() => _future = cekServer());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Status Server')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Koneksi TabungKu Cloud',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          const Card(
            child: ListTile(
              leading: Icon(Icons.link),
              title: Text('Alamat API'),
              subtitle: SelectableText(apiUrl),
            ),
          ),
          const SizedBox(height: 12),
          FutureBuilder<StatusServer>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }

              if (snapshot.hasError || !snapshot.hasData) {
                return Column(
                  children: [
                    const Card(
                      child: ListTile(
                        leading: Icon(Icons.error, color: Colors.red),
                        title: Text('Server tidak terhubung'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text('Detail: ${snapshot.error}'),
                  ],
                );
              }

              final server = snapshot.data!;
              final terhubung = server.status == 'ok';

              return Column(
                children: [
                  Card(
                    child: ListTile(
                      leading: Icon(
                        terhubung ? Icons.check_circle : Icons.error,
                        color: terhubung ? Colors.green : Colors.red,
                      ),
                      title: Text(
                        terhubung
                            ? 'Server terhubung'
                            : 'Status server bermasalah',
                      ),
                      subtitle: Text('Status: ${server.status}'),
                    ),
                  ),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          title: const Text('Waktu Server'),
                          subtitle: Text(server.waktuServer),
                        ),
                        ListTile(
                          title: const Text('Latensi'),
                          subtitle: Text('${server.latensi.inMilliseconds} ms'),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _periksaLagi,
            icon: const Icon(Icons.refresh),
            label: const Text('Periksa Lagi'),
          ),
        ],
      ),
    );
  }
}

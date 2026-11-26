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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Status Server')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Alamat API: ${apiUrl.value}'),
          const SizedBox(height: 16),
          FutureBuilder<StatusServer>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'API: tidak terhubung',
                      style: TextStyle(color: Colors.red),
                    ),
                    const Text('Database: tidak diketahui'),
                    Text('Kesalahan: ${snapshot.error}'),
                  ],
                );
              }
              final data = snapshot.data!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.check_circle, color: Colors.green),
                    title: Text('API: terhubung'),
                  ),
                  Text('Status API: ${data.status}'),
                  const SizedBox(height: 8),
                  Text(
                    data.databaseSehat
                        ? 'Database: sehat'
                        : 'Database: tidak terhubung',
                    style: TextStyle(
                      color: data.databaseSehat ? Colors.green : Colors.red,
                    ),
                  ),
                  if (data.mysqlVersion != null)
                    Text('Versi MySQL: ${data.mysqlVersion}'),
                  if (data.detail != null) Text('Detail: ${data.detail}'),
                  const SizedBox(height: 8),
                  Text('Waktu server: ${data.waktuServer}'),
                  Text('Latensi: ${data.latensi.inMilliseconds} ms'),
                ],
              );
            },
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () => setState(() => _future = cekServer()),
            icon: const Icon(Icons.refresh),
            label: const Text('Periksa lagi'),
          ),
        ],
      ),
    );
  }
}

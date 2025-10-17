import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'features_page.dart';
import 'dashboard_page.dart';

class VersionsPage extends StatefulWidget {
  const VersionsPage({super.key});

  @override
  State<VersionsPage> createState() => _VersionsPageState();
}

class _VersionsPageState extends State<VersionsPage> {
  final TextEditingController _controller = TextEditingController();
  final CollectionReference versions =
  FirebaseFirestore.instance.collection('versions');

  Future<void> _addVersion() async {
    if (_controller.text.isNotEmpty) {
      await versions.add({
        'name': _controller.text.trim(),
        'date': DateTime.now().toString(),
      });
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('App Versions'),
        actions: [
          IconButton(
            icon: const Icon(Icons.dashboard),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const DashboardPage()),
              );
            },
          )
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: versions.orderBy('date', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final docs = snapshot.data!.docs;
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final version = docs[index];
              return Card(
                margin: const EdgeInsets.all(8),
                child: ListTile(
                  title: Text(version['name']),
                  subtitle: Text("Created: ${version['date'].split(' ')[0]}"),
                  trailing: const Icon(Icons.arrow_forward_ios),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => FeaturesPage(
                        versionId: version.id,
                        versionName: version['name'],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text("Add Version"),
            content: TextField(
              controller: _controller,
              decoration: const InputDecoration(hintText: "Enter version name"),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
              ElevatedButton(
                  onPressed: () {
                    _addVersion();
                    Navigator.pop(context);
                  },
                  child: const Text("Add")),
            ],
          ),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}

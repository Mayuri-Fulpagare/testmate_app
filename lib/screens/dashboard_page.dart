import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:csv/csv.dart';
import 'package:path_provider/path_provider.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final versionsRef = FirebaseFirestore.instance.collection('versions');
  final Map<String, TextEditingController> commentControllers = {};

  /// Export all versions and features to CSV
  Future<void> exportCSV(BuildContext context) async {
    final versionsSnapshot = await versionsRef.get();

    List<List<String>> csvData = [
      ["Version", "Feature", "Status", "Priority", "Comments"]
    ];

    for (var version in versionsSnapshot.docs) {
      final featuresSnapshot =
      await versionsRef.doc(version.id).collection('features').get();

      for (var feature in featuresSnapshot.docs) {
        csvData.add([
          version['name'],
          feature['name'],
          feature['status'],
          feature['priority'],
          feature['comments'] ?? ""
        ]);
      }
    }

    String csv = const ListToCsvConverter().convert(csvData);

    // Save to Downloads folder
    Directory? directory;
    if (Platform.isAndroid || Platform.isIOS) {
      directory = await getDownloadsDirectory();
    } else {
      directory = await getApplicationDocumentsDirectory();
    }

    final path = '${directory!.path}/testmate_summary.csv';
    final file = File(path);
    await file.writeAsString(csv);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('CSV exported to $path')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Dashboard / Summary"),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: "Export CSV",
            onPressed: () => exportCSV(context),
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: versionsRef.snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

          final versionDocs = snapshot.data!.docs;

          int totalFeatures = 0;
          int pending = 0;
          int passed = 0;
          int failed = 0;

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ...versionDocs.map((version) {
                final versionId = version.id;

                return StreamBuilder<QuerySnapshot>(
                  stream: versionsRef.doc(versionId).collection('features').snapshots(),
                  builder: (context, featureSnap) {
                    if (!featureSnap.hasData) return const SizedBox();

                    final features = featureSnap.data!.docs;

                    // Update counts safely
                    totalFeatures += features.length;
                    for (var f in features) {
                      if (f['status'] == 'Pending') pending++;
                      if (f['status'] == 'Passed') passed++;
                      if (f['status'] == 'Failed') failed++;
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Version: ${version['name']}",
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 18),
                        ),
                        const SizedBox(height: 8),
                        ...features.map((feature) {
                          commentControllers[feature.id] ??=
                              TextEditingController(text: feature['comments'] ?? '');

                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 6),
                            child: Padding(
                              padding: const EdgeInsets.all(8.0),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    feature['name'],
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold, fontSize: 16),
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Text("Status: "),
                                      Text(feature['status']),
                                      const SizedBox(width: 20),
                                      const Text("Priority: "),
                                      DropdownButton<String>(
                                        value: feature['priority'],
                                        items: ['Low', 'Medium', 'High']
                                            .map((p) => DropdownMenuItem(
                                            value: p, child: Text(p)))
                                            .toList(),
                                        onChanged: (value) {
                                          FirebaseFirestore.instance
                                              .collection('versions')
                                              .doc(versionId)
                                              .collection('features')
                                              .doc(feature.id)
                                              .update({'priority': value});
                                          setState(() {}); // refresh UI
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  TextField(
                                    controller: commentControllers[feature.id],
                                    decoration: const InputDecoration(
                                      labelText: 'Comments',
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  ElevatedButton(
                                    onPressed: () {
                                      FirebaseFirestore.instance
                                          .collection('versions')
                                          .doc(versionId)
                                          .collection('features')
                                          .doc(feature.id)
                                          .update({
                                        'comments':
                                        commentControllers[feature.id]!.text
                                      });
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                            content: Text("Comment saved!")),
                                      );
                                    },
                                    child: const Text('Save Comment'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                        const SizedBox(height: 12),
                      ],
                    );
                  },
                );
              }).toList(),

              // Overall summary card
              Card(
                color: Colors.cyan[50],
                margin: const EdgeInsets.symmetric(vertical: 8),
                child: ListTile(
                  title: const Text(
                    "Overall Summary",
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(
                      "Total Features: $totalFeatures\nPending: $pending, Passed: $passed, Failed: $failed"),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

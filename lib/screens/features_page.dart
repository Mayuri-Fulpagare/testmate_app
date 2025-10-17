import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FeaturesPage extends StatefulWidget {
  final String versionId; // Version where we add features
  final String versionName;

  const FeaturesPage({
    super.key,
    required this.versionId,
    required this.versionName,
  });

  @override
  State<FeaturesPage> createState() => _FeaturesPageState();
}

class _FeaturesPageState extends State<FeaturesPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _commentsController = TextEditingController();
  String _status = 'Pending';
  String _priority = 'High';

  final CollectionReference featuresRef = FirebaseFirestore.instance.collection('versions');

  void _addFeature() async {
    if (_formKey.currentState!.validate()) {
      await featuresRef
          .doc(widget.versionId)
          .collection('features')
          .add({
        'name': _nameController.text.trim(),
        'status': _status,
        'priority': _priority,
        'comments': _commentsController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Clear form
      _nameController.clear();
      _commentsController.clear();
      setState(() {
        _status = 'Pending';
        _priority = 'High';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Feature added successfully!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Features for ${widget.versionName}'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Feature Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                    value!.isEmpty ? 'Enter feature name' : null,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Text('Status: '),
                      const SizedBox(width: 10),
                      DropdownButton<String>(
                        value: _status,
                        items: ['Pending', 'Passed', 'Failed']
                            .map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(s),
                        ))
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            _status = value!;
                          });
                        },
                      ),
                      const SizedBox(width: 30),
                      const Text('Priority: '),
                      const SizedBox(width: 10),
                      DropdownButton<String>(
                        value: _priority,
                        items: ['Low', 'Medium', 'High']
                            .map((p) => DropdownMenuItem(
                          value: p,
                          child: Text(p),
                        ))
                            .toList(),
                        onChanged: (value) {
                          setState(() {
                            _priority = value!;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _commentsController,
                    decoration: const InputDecoration(
                      labelText: 'Comments',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: _addFeature,
                    child: const Text('Add Feature'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Divider(),
            const SizedBox(height: 10),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: featuresRef
                    .doc(widget.versionId)
                    .collection('features')
                    .orderBy('createdAt', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final features = snapshot.data!.docs;

                  if (features.isEmpty) {
                    return const Center(child: Text('No features added yet.'));
                  }

                  return ListView.builder(
                    itemCount: features.length,
                    itemBuilder: (context, index) {
                      final feature = features[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          title: Text(feature['name']),
                          subtitle: Text(
                              'Status: ${feature['status']}, Priority: ${feature['priority']}\nComments: ${feature['comments'] ?? ""}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete, color: Colors.red),
                            onPressed: () async {
                              await featuresRef
                                  .doc(widget.versionId)
                                  .collection('features')
                                  .doc(feature.id)
                                  .delete();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Feature deleted')),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

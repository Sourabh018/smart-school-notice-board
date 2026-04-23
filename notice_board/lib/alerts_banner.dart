import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AlertsBanner extends StatelessWidget {
  const AlertsBanner({super.key});

  Color _color(String type) =>
      type == 'Urgent' ? Colors.red : type == 'Warning' ? Colors.orange : Colors.blue;
  IconData _icon(String type) =>
      type == 'Urgent' ? Icons.priority_high : type == 'Warning' ? Icons.warning_amber_outlined : Icons.info_outline;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('alerts')
          .where('active', isEqualTo: true)
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return const SizedBox.shrink();
        return Column(
          children: docs.map((doc) {
            final d = doc.data() as Map<String, dynamic>;
            final type = d['type'] ?? 'Info';
            final color = _color(type);
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withOpacity(0.4)),
              ),
              child: Row(children: [
                Icon(_icon(type), color: color, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(d['title'] ?? '', style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 13)),
                  Text(d['message'] ?? '', style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
                ])),
              ]),
            );
          }).toList(),
        );
      },
    );
  }
}

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

const _kGrad1  = Color(0xFF1A237E);
const _kGrad2  = Color(0xFF4A148C);
const _kBg     = Color(0xFFF4F6F9);

class UserManagementScreen extends StatelessWidget {
  final int initialTab;
  const UserManagementScreen({super.key, this.initialTab = 0});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      initialIndex: initialTab,
      child: Scaffold(
        backgroundColor: _kBg,
        appBar: AppBar(
          title: const Text('User Management'),
          backgroundColor: _kGrad1,
          foregroundColor: Colors.white,
          elevation: 0,
          bottom: const TabBar(
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: Colors.white,
            indicatorWeight: 3,
            tabs: [
              Tab(icon: Icon(Icons.school_outlined),   text: 'Students'),
              Tab(icon: Icon(Icons.person_outlined),   text: 'Teachers'),
              Tab(icon: Icon(Icons.family_restroom),   text: 'Parents'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _StudentsTab(),
            _TeachersTab(),
            _ParentsTab(),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════
// DELETE HELPER — shared
// ══════════════════════════════════════════════
Future<void> _deleteUser(
  BuildContext context, {
  required String docId,
  required String collection,
  required String displayName,
  String? linkedEmail,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Confirm Delete'),
      content: Text(
        'Permanently delete "$displayName"?\nThis cannot be undone.',
        style: const TextStyle(fontSize: 14),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete', style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  try {
    final db = FirebaseFirestore.instance;
    final batch = db.batch();

    // delete from role collection
    batch.delete(db.collection(collection).doc(docId));

    // delete from `users` collection by email
    if (linkedEmail != null && linkedEmail.isNotEmpty) {
      final usersSnap = await db
          .collection('users')
          .where('email', isEqualTo: linkedEmail)
          .limit(1)
          .get();
      for (final d in usersSnap.docs) {
        batch.delete(d.reference);
      }
    }

    // if parent → also delete their linked student records
    if (collection == 'parents') {
      final studentsSnap = await db
          .collection('students')
          .where('parentId', isEqualTo: docId)
          .get();
      for (final d in studentsSnap.docs) {
        batch.delete(d.reference);
      }
    }

    await batch.commit();

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$displayName deleted'),
          backgroundColor: Colors.green,
        ),
      );
    }
  } catch (e) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delete failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}

// ══════════════════════════════════════════════
// STUDENTS TAB
// ══════════════════════════════════════════════
class _StudentsTab extends StatefulWidget {
  const _StudentsTab();
  @override
  State<_StudentsTab> createState() => _StudentsTabState();
}

class _StudentsTabState extends State<_StudentsTab> {
  String _selectedClass = 'All';
  final List<String> _classes = [
    'All','Class 1','Class 2','Class 3','Class 4','Class 5','Class 6',
    'Class 7','Class 8','Class 9','Class 10','Class 11','Class 12',
  ];

  Stream<QuerySnapshot> get _stream {
    final ref = FirebaseFirestore.instance.collection('students');
    if (_selectedClass == 'All') return ref.snapshots();
    return ref.where('className', isEqualTo: _selectedClass.replaceAll('Class ', '')).snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      _ClassFilter(classes: _classes, selected: _selectedClass, onSelect: (c) => setState(() => _selectedClass = c)),
      Expanded(
        child: StreamBuilder<QuerySnapshot>(
          stream: _stream,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) return const _Loader();
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) return _Empty('No students found', Icons.school_outlined);
            return Column(children: [
              _CountBar(docs.length, 'student', Icons.school_outlined),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final doc = docs[i];
                    final d = doc.data() as Map<String, dynamic>;
                    final name = d['studentName'] ?? d['name'] ?? 'Unknown';
                    return _UserCard(
                      name:     name,
                      subtitle: 'Class ${d['className'] ?? '-'} • Div ${d['division'] ?? '-'}',
                      info:     d['parentName'] != null ? 'Parent: ${d['parentName']}' : '',
                      color:    Colors.orange,
                      icon:     Icons.school_outlined,
                      onDelete: () => _deleteUser(
                        context,
                        docId:      doc.id,
                        collection: 'students',
                        displayName: name,
                      ),
                    );
                  },
                ),
              ),
            ]);
          },
        ),
      ),
    ]);
  }
}

// ══════════════════════════════════════════════
// TEACHERS TAB
// ══════════════════════════════════════════════
class _TeachersTab extends StatelessWidget {
  const _TeachersTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('teachers').snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const _Loader();
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return _Empty('No teachers registered', Icons.person_outlined);
        return Column(children: [
          _CountBar(docs.length, 'teacher', Icons.person_outlined),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: docs.length,
              itemBuilder: (_, i) {
                final doc = docs[i];
                final d = doc.data() as Map<String, dynamic>;
                final name    = d['teacherName'] ?? d['name'] ?? 'Unknown';
                final email   = d['email'] ?? '';
                final phone   = d['phone'] ?? '';
                final classes = d['assignedClasses'] as List<dynamic>? ?? [];
                final classStr = classes.isEmpty
                    ? (d['class'] != null ? 'Class ${d['class']} ${d['division'] ?? ''}' : 'No class')
                    : classes.map((c) => 'Class ${c['class']} ${c['division']} (${c['subject']})').join(', ');

                return _UserCard(
                  name:     name,
                  subtitle: email,
                  info:     classStr,
                  extra:    phone.isNotEmpty ? phone : null,
                  color:    Colors.teal,
                  icon:     Icons.person_outlined,
                  onDelete: () => _deleteUser(
                    context,
                    docId:       doc.id,
                    collection:  'teachers',
                    displayName: name,
                    linkedEmail: email,
                  ),
                );
              },
            ),
          ),
        ]);
      },
    );
  }
}

// ══════════════════════════════════════════════
// PARENTS TAB
// ══════════════════════════════════════════════
class _ParentsTab extends StatelessWidget {
  const _ParentsTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('parents').snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const _Loader();
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) return _Empty('No parents registered', Icons.family_restroom);
        return Column(children: [
          _CountBar(docs.length, 'parent', Icons.family_restroom),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: docs.length,
              itemBuilder: (_, i) {
                final doc = docs[i];
                final d        = doc.data() as Map<String, dynamic>;
                final name     = d['parentName'] ?? d['name'] ?? 'Unknown';
                final email    = d['email'] ?? '';
                final phone    = d['phone'] ?? '';
                final children = d['children'] as List<dynamic>? ?? [];
                final childStr = children.isEmpty
                    ? (d['childName'] ?? 'No children')
                    : children.map((c) => '${c['childName']} (Cl.${c['class']}-${c['division']})').join(', ');

                return _UserCard(
                  name:     name,
                  subtitle: email,
                  info:     'Children: $childStr',
                  extra:    phone.isNotEmpty ? phone : null,
                  color:    Colors.purple,
                  icon:     Icons.family_restroom,
                  onDelete: () => _deleteUser(
                    context,
                    docId:       doc.id,
                    collection:  'parents',
                    displayName: name,
                    linkedEmail: email,
                  ),
                );
              },
            ),
          ),
        ]);
      },
    );
  }
}

// ══════════════════════════════════════════════
// SHARED WIDGETS — UI identical to original
// ══════════════════════════════════════════════
class _ClassFilter extends StatelessWidget {
  final List<String> classes;
  final String selected;
  final ValueChanged<String> onSelect;
  const _ClassFilter({required this.classes, required this.selected, required this.onSelect});

  @override
  Widget build(BuildContext context) => Container(
    color: Colors.white,
    padding: const EdgeInsets.all(12),
    child: SizedBox(
      height: 36,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: classes.length,
        itemBuilder: (_, i) {
          final cls = classes[i];
          final sel = cls == selected;
          return GestureDetector(
            onTap: () => onSelect(cls),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: sel ? _kGrad1 : Colors.grey[200],
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(cls, style: TextStyle(color: sel ? Colors.white : Colors.black, fontWeight: FontWeight.w500, fontSize: 13)),
            ),
          );
        },
      ),
    ),
  );
}

class _CountBar extends StatelessWidget {
  final int count;
  final String label;
  final IconData icon;
  const _CountBar(this.count, this.label, this.icon);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    color: Colors.indigo.shade50,
    child: Row(children: [
      Icon(icon, color: _kGrad1, size: 16),
      const SizedBox(width: 8),
      Text('$count $label${count == 1 ? '' : 's'} total',
          style: const TextStyle(color: _kGrad1, fontWeight: FontWeight.w600)),
    ]),
  );
}

// ── _UserCard: UI identical, added onDelete callback ──
class _UserCard extends StatelessWidget {
  final String name, subtitle, info;
  final String? extra;
  final Color color;
  final IconData icon;
  final VoidCallback onDelete;   // ← only addition

  const _UserCard({
    required this.name,
    required this.subtitle,
    required this.info,
    this.extra,
    required this.color,
    required this.icon,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
    ),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      CircleAvatar(
        backgroundColor: color.withOpacity(0.12),
        child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
            style: TextStyle(color: color, fontWeight: FontWeight.bold)),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(subtitle, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
        ],
        if (info.isNotEmpty) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(6)),
            child: Text(info, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w600)),
          ),
        ],
        if (extra != null) ...[
          const SizedBox(height: 4),
          Row(children: [
            Icon(Icons.phone_outlined, size: 11, color: Colors.grey[400]),
            const SizedBox(width: 3),
            Text(extra!, style: TextStyle(color: Colors.grey[500], fontSize: 11)),
          ]),
        ],
      ])),
      // ── delete icon (same red icon as before, now wired) ──
      IconButton(
        icon: const Icon(Icons.delete_outline, color: Colors.red),
        tooltip: 'Delete',
        onPressed: onDelete,
      ),
    ]),
  );
}

class _Loader extends StatelessWidget {
  const _Loader();
  @override
  Widget build(BuildContext context) => const Center(child: CircularProgressIndicator(color: _kGrad1));
}

Widget _Empty(String msg, IconData icon) => Center(
  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
    Icon(icon, size: 64, color: Colors.grey[300]),
    const SizedBox(height: 16),
    Text(msg, style: TextStyle(color: Colors.grey[500], fontSize: 16)),
  ]),
);
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'auth_provider.dart';
import 'notification_service.dart';

const _kGrad1 = Color(0xFF1A237E);
const _kGrad2 = Color(0xFF4A148C);

class PendingRequestsScreen extends StatelessWidget {
  const PendingRequestsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AppAuthProvider>(context);
    final firestore = FirebaseFirestore.instance;
    
    Query query = firestore.collection('registrationRequests').where('status', isEqualTo: 'pending');
    
    if (auth.isTeacher) {
      query = query.where('role', whereIn: ['parent', 'parent_child_addition']).where('targetClass', isEqualTo: auth.primaryClass);
    } else if (auth.isAdmin) {
      // Admin sees teacher registrations + class additions
      query = query.where('role', whereIn: [
        'teacher',
        'teacher_class_addition',
      ]);
    } else {
      return const Scaffold(body: Center(child: Text('Unauthorized access')));
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: _buildAppBar(0),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            appBar: _buildAppBar(0),
            body: Center(child: Text('Error: ${snapshot.error}')),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        final count = docs.length;

        return Scaffold(
          appBar: _buildAppBar(count),
          body: docs.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.inbox_outlined, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text('No pending requests', style: TextStyle(fontSize: 18, color: Colors.grey)),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final reqUid = data['uid'] ?? docs[index].id;
                    final role = data['role'] ?? '';
                    final name = data['name'] ?? 'Unknown';
                    final email = data['email'] ?? 'No email';
                    final createdAt = data['createdAt'] as Timestamp?;
                    final dateStr = createdAt != null ? DateFormat('MMM dd, yyyy').format(createdAt.toDate()) : 'Unknown date';
                    
                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: _kGrad1.withOpacity(0.1),
                                  foregroundColor: _kGrad1,
                                  child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?'),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                      Text(email, style: const TextStyle(color: Colors.grey, fontSize: 14)),
                                    ],
                                  ),
                                ),
                                Text(dateStr, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                              ],
                            ),
                            const SizedBox(height: 12),
                            if (role == 'parent') ...[
                              _buildParentDetails(data),
                            ] else if (role == 'teacher') ...[
                              _buildTeacherDetails(data),
                            ] else if (role == 'parent_child_addition') ...[
                              _buildAdditionDetails(
                                icon: Icons.person_add_outlined,
                                label: 'New Child Request',
                                detail: () {
                                  final c = data['newChild'] as Map<String, dynamic>? ?? {};
                                  return 'Child: ${c['childName'] ?? '-'} • Class ${c['class'] ?? '-'}-${c['division'] ?? '-'}';
                                }(),
                              ),
                            ] else if (role == 'teacher_class_addition') ...[
                              _buildAdditionDetails(
                                icon: Icons.class_outlined,
                                label: 'New Class Request',
                                detail: () {
                                  final c = data['newClass'] as Map<String, dynamic>? ?? {};
                                  return 'Class ${c['class'] ?? '-'}-${c['division'] ?? '-'} • ${c['subject'] ?? '-'}';
                                }(),
                              ),
                            ],
                            const SizedBox(height: 16),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                OutlinedButton(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red,
                                    side: const BorderSide(color: Colors.red),
                                  ),
                                  onPressed: () => _handleReject(context, auth, firestore, reqUid, role, docs[index].id, name),
                                  child: const Text('Reject'),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                  ),
                                  onPressed: () => _handleApprove(context, auth, firestore, reqUid, role, docs[index].id, data),
                                  child: const Text('Approve'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        );
      },
    );
  }

  AppBar _buildAppBar(int count) {
    return AppBar(
      flexibleSpace: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [_kGrad1, _kGrad2]),
        ),
      ),
      title: Row(
        children: [
          const Text('Pending Requests'),
          if (count > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.redAccent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$count',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
              ),
            ),
          ]
        ],
      ),
      foregroundColor: Colors.white,
    );
  }

  Widget _buildParentDetails(Map<String, dynamic> data) {
    final children = data['children'] as List<dynamic>? ?? [];
    if (children.isEmpty) return const SizedBox();
    final firstChild = children.first as Map<String, dynamic>;
    final childName = firstChild['childName'] ?? 'Unknown';
    final cls = firstChild['class'] ?? '-';
    final div = firstChild['division'] ?? '-';
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.person_outline, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Child: $childName • Class $cls-$div',
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeacherDetails(Map<String, dynamic> data) {
    final classes = data['assignedClasses'] as List<dynamic>? ?? [];
    if (classes.isEmpty) return const SizedBox();
    
    final classStrings = classes.map((c) {
      final cls = c['class'] ?? '-';
      final div = c['division'] ?? '-';
      return '$cls-$div';
    }).join(', ');
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(Icons.class_outlined, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Classes: $classStrings',
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdditionDetails({required IconData icon, required String label, required String detail}) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(8)),
      child: Row(children: [
        Icon(icon, size: 16, color: Colors.indigo),
        const SizedBox(width: 8),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600)),
          Text(detail, style: const TextStyle(fontSize: 14, color: Colors.black87)),
        ])),
      ]),
    );
  }

  Future<void> _handleApprove(BuildContext context, AppAuthProvider auth, FirebaseFirestore firestore, String uid, String role, String docId, Map<String, dynamic> data) async {
    try {
      final batch = firestore.batch();
      final reviewerUid = auth.user?.uid ?? 'unknown';
      final name = data['name'] ?? 'User';
      
      batch.update(firestore.collection('registrationRequests').doc(docId), {
        'status': 'approved',
        'reviewedBy': reviewerUid,
        'reviewedAt': FieldValue.serverTimestamp(),
      });
      
      if (role == 'parent') {
        batch.update(firestore.collection('users').doc(uid), {'status': 'approved'});
        batch.update(firestore.collection('parents').doc(uid), {'status': 'approved'});
      } else if (role == 'teacher') {
        batch.update(firestore.collection('users').doc(uid), {'status': 'approved'});
        batch.update(firestore.collection('teachers').doc(uid), {'status': 'approved'});
      } else if (role == 'parent_child_addition') {
        final newChild = data['newChild'] as Map<String, dynamic>? ?? {};
        batch.update(firestore.collection('parents').doc(uid), {
          'children': FieldValue.arrayUnion([newChild]),
        });
        batch.update(firestore.collection('users').doc(uid), {
          'children': FieldValue.arrayUnion([newChild]),
        });
      } else if (role == 'teacher_class_addition') {
        final newClass = data['newClass'] as Map<String, dynamic>? ?? {};
        batch.update(firestore.collection('teachers').doc(uid), {
          'assignedClasses': FieldValue.arrayUnion([newClass]),
        });
        batch.update(firestore.collection('users').doc(uid), {
          'assignedClasses': FieldValue.arrayUnion([newClass]),
        });
      }
      
      await batch.commit();

      await NotificationService.showInstantNotification(
        'Request Approved',
        '$name\'s request has been approved successfully.',
      );
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request approved'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _handleReject(BuildContext context, AppAuthProvider auth, FirebaseFirestore firestore, String uid, String role, String docId, String name) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Request'),
        content: const Text('Are you sure you want to reject this request? The user will not be able to log in.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reject', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final batch = firestore.batch();
      final reviewerUid = auth.user?.uid ?? 'unknown';
      
      batch.update(firestore.collection('registrationRequests').doc(docId), {
        'status': 'rejected',
        'reviewedBy': reviewerUid,
        'reviewedAt': FieldValue.serverTimestamp(),
      });
      
      if (role == 'parent') {
        batch.update(firestore.collection('users').doc(uid), {'status': 'rejected'});
        batch.update(firestore.collection('parents').doc(uid), {'status': 'rejected'});
      } else if (role == 'teacher') {
        batch.update(firestore.collection('users').doc(uid), {'status': 'rejected'});
        batch.update(firestore.collection('teachers').doc(uid), {'status': 'rejected'});
      }
      // For addition requests (parent_child_addition, teacher_class_addition),
      // only mark the request as rejected — no user/collection status change needed.
      
      await batch.commit();
      
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request rejected'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'auth_provider.dart';
import 'login_screen.dart';
import 'create_notice_screen.dart';
import 'edit_notice_screen.dart';
import 'notice_model.dart';
import 'notice_detail_screen.dart';
import 'notice_service.dart';
import 'alerts_banner.dart';
import 'theme_provider.dart';
import 'pending_requests_screen.dart';

// ─── Theme constants matching admin/parent dashboard ───
const _kGrad1 = Color(0xFF1A237E);
const _kGrad2 = Color(0xFF4A148C);
const _kAccent = Color(0xFF1A237E);
const _kBg = Color(0xFFF4F6F9);

/// Teacher Dashboard implementing the specified UI/UX design.
/// Focuses on speed, simplicity, and content creation.
class TeacherHomeScreen extends StatefulWidget {
  const TeacherHomeScreen({super.key});

  @override
  State<TeacherHomeScreen> createState() => _TeacherHomeScreenState();
}

class _TeacherHomeScreenState extends State<TeacherHomeScreen> {
  int _selectedClassIndex = 0; // 0 = All
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  void _confirmLogout(BuildContext context, AppAuthProvider auth) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await auth.logout();
              if (mounted) {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AppAuthProvider>(context);

    // Show pending/rejected screen instead of dashboard
    if (auth.isPending) return _buildPendingScreen(context, auth);

    final uid = auth.user?.uid ?? '';
    final assignedClasses = auth.assignedClasses;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: CustomScrollView(
        slivers: [
          _buildHeader(auth),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildClassRibbon(assignedClasses),
                  const SizedBox(height: 24),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AlertsBanner(),
                        const SizedBox(height: 16),
                        _buildOverviewAndNotices(uid, assignedClasses),
                        const SizedBox(height: 80), // Padding for FAB
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const CreateNoticeScreen()),
        ),
        backgroundColor: _kGrad2,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Create Notice', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildPendingScreen(BuildContext context, AppAuthProvider auth) {
    final teacherName = auth.teacherName.isNotEmpty ? auth.teacherName : (auth.displayName ?? 'Teacher');
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: _kGrad1,
        foregroundColor: Colors.white,
        title: const Text('Teacher Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Check status',
            onPressed: auth.refreshTeacherData,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _confirmLogout(context, auth),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.orange.shade50,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.hourglass_top_rounded, size: 64, color: Colors.orange.shade400),
              ),
              const SizedBox(height: 24),
              const Text('Approval Pending',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Text(
                'Hi $teacherName, your registration is awaiting approval from an Administrator.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: Colors.grey.shade600, height: 1.5),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange.shade200),
                ),
                child: const Row(children: [
                  Icon(Icons.info_outline, color: Colors.orange),
                  SizedBox(width: 12),
                  Expanded(child: Text(
                    'Once an administrator approves your request, you will have full access to manage your classes and notices.',
                    style: TextStyle(fontSize: 13),
                  )),
                ]),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh Status'),
                onPressed: auth.refreshTeacherData,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════
  //  HEADER SECTION
  // ════════════════════════════════════════════════
  Widget _buildHeader(AppAuthProvider auth) {
    final name = auth.teacherName.isNotEmpty ? auth.teacherName : (auth.displayName ?? 'Teacher');
    final subject = auth.teacherSubject.isNotEmpty ? auth.teacherSubject : 'General';
    final assignedClasses = auth.assignedClasses;

    // Subtitle: multi-class or single subject
    final subtitle = assignedClasses.length > 1
        ? '${assignedClasses.length} Classes Assigned'
        : '$subject Teacher';

    return SliverAppBar(
      expandedHeight: 160.0,
      floating: false,
      pinned: true,
      backgroundColor: _kGrad1,
      elevation: 0,
      actions: [
        Consumer<ThemeProvider>(
          builder: (context, theme, _) => IconButton(
            icon: Icon(theme.isDark ? Icons.light_mode : Icons.dark_mode, color: Colors.white),
            tooltip: 'Toggle theme',
            onPressed: theme.toggle,
          ),
        ),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('registrationRequests')
              .where('role', whereIn: ['parent', 'parent_child_addition'])
              .where('status', isEqualTo: 'pending')
              .where('targetClass', isEqualTo: auth.primaryClass)
              .snapshots(),
          builder: (context, snap) {
            final count = snap.data?.docs.length ?? 0;
            return Stack(clipBehavior: Clip.none, children: [
              IconButton(
                icon: const Icon(Icons.people_outline, color: Colors.white),
                tooltip: 'Pending Approvals',
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const PendingRequestsScreen())),
              ),
              if (count > 0)
                Positioned(
                  right: 6, top: 6,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                    constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                    child: Text('$count',
                        style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center),
                  ),
                ),
            ]);
          },
        ),
        IconButton(
          icon: const Icon(Icons.logout, color: Colors.white),
          tooltip: 'Logout',
          onPressed: () => _confirmLogout(context, auth),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        background: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_kGrad1, _kGrad2],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.white24,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'T',
                      style: const TextStyle(fontSize: 26, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Welcome back,',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          name,
                          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: const TextStyle(color: Colors.white70, fontSize: 14),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ════════════════════════════════════════════════
  //  CLASS SELECTION RIBBON
  // ════════════════════════════════════════════════
  Widget _buildClassRibbon(List<Map<String, String>> assignedClasses) {
    final labels = <String>['All'];
    for (var cls in assignedClasses) {
      final className = cls['class'] ?? '';
      final division = cls['division'] ?? '';
      if (className.isNotEmpty) {
        labels.add('$className-$division');
      }
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 40,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: labels.length,
            itemBuilder: (context, index) {
              final label = labels[index];
              final isSelected = _selectedClassIndex == index;
              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: FilterChip(
                  label: Text(index == 0 ? 'All' : 'Class $label'),
                  selected: isSelected,
                  onSelected: (bool selected) {
                    setState(() => _selectedClassIndex = index);
                  },
                  backgroundColor: Theme.of(context).cardColor,
                  selectedColor: _kAccent.withOpacity(0.15),
                  checkmarkColor: _kAccent,
                  labelStyle: TextStyle(
                    color: isSelected ? _kAccent : Theme.of(context).textTheme.bodyLarge?.color,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: isSelected ? _kAccent : Colors.grey.shade300,
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: const EdgeInsets.only(right: 16, top: 4),
            child: TextButton.icon(
              icon: const Icon(Icons.add, size: 16, color: _kAccent),
              label: const Text('Add Class', style: TextStyle(color: _kAccent, fontSize: 13)),
              onPressed: () => _showAddClassSheet(context),
            ),
          ),
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════
  //  OVERVIEW + NOTICES (single stream, shared data)
  // ════════════════════════════════════════════════
  Widget _buildOverviewAndNotices(String uid, List<Map<String, String>> assignedClasses) {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('notices').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator(color: _kAccent)));
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error loading notices.', style: TextStyle(color: Colors.grey.shade600)));
        }

        final allDocs = snapshot.data?.docs ?? [];

        // Get teacher's class numbers for filtering
        final teacherClassNums = assignedClasses.map((c) => c['class'] ?? '').toSet();

        // Filter: notices targeting teacher's classes
        var classFilteredDocs = allDocs.where((doc) {
          final d = doc.data() as Map<String, dynamic>;
          final targets = List<String>.from(d['targetClasses'] ?? []);
          final legacy = d['targetClass'] as String? ?? '';
          if (targets.contains('All Classes') || legacy == 'All') return true;
          for (final cls in teacherClassNums) {
            if (targets.contains(cls) || legacy == cls) return true;
          }
          return false;
        }).toList();

        // Apply selected class filter for ribbon
        if (_selectedClassIndex > 0 && _selectedClassIndex <= assignedClasses.length) {
          final selClass = assignedClasses[_selectedClassIndex - 1];
          final cls = selClass['class'] ?? '';
          classFilteredDocs = classFilteredDocs.where((doc) {
            final d = doc.data() as Map<String, dynamic>;
            final targets = List<String>.from(d['targetClasses'] ?? []);
            final legacy = d['targetClass'] as String? ?? '';
            return targets.contains(cls) || targets.contains('All Classes') || legacy == cls || legacy == 'All';
          }).toList();
        }

        // Stats
        final myNotices = classFilteredDocs.where((doc) => (doc.data() as Map<String, dynamic>)['createdBy'] == uid).length;
        final classNoticesCount = classFilteredDocs.length;

        // Sort client-side by createdAt descending
        classFilteredDocs.sort((a, b) {
          final aD = a.data() as Map<String, dynamic>;
          final bD = b.data() as Map<String, dynamic>;
          final at = (aD['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0);
          final bt = (bD['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0);
          return bt.compareTo(at);
        });

        // Limit to 10
        final displayDocs = classFilteredDocs.length > 10 ? classFilteredDocs.sublist(0, 10) : classFilteredDocs;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Stats Row ───
            Row(
              children: [
                Expanded(
                  child: _StatCardSimple(
                    title: 'My Notices',
                    count: myNotices,
                    icon: Icons.post_add_outlined,
                    color: Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCardSimple(
                    title: 'Class Notices',
                    count: classNoticesCount,
                    icon: Icons.campaign_outlined,
                    color: _kAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // ─── Recent Notices Header ───
            const Text(
              'Recent Notices',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _kAccent),
            ),
            const SizedBox(height: 12),

            // ─── Notices List ───
            if (displayDocs.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32.0),
                  child: Column(
                    children: [
                      Icon(Icons.edit_note_outlined, size: 64, color: Colors.grey.shade300),
                      const SizedBox(height: 16),
                      Text(
                        _selectedClassIndex == 0
                            ? 'No notices found.\nTap Create Notice to start!'
                            : 'No notices found for this class.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: displayDocs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final data = displayDocs[index].data() as Map<String, dynamic>;
                  data['id'] = displayDocs[index].id;
                  final isOwn = data['createdBy'] == uid;
                  return _NoticeCard(data: data, isOwn: isOwn);
                },
              ),
          ],
        );
      },
    );
  }

  void _showAddClassSheet(BuildContext context) {
    final auth = Provider.of<AppAuthProvider>(context, listen: false);
    String selectedClass = '1';
    String selectedDiv = 'A';
    final subjectCtrl = TextEditingController();
    bool isLoading = false;
    final classes = ['1','2','3','4','5','6','7','8','9','10','11','12'];
    final divisions = ['A','B','C','D','E'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            left: 20, right: 20, top: 24,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Add New Class', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Request will be sent to admin for approval', style: TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: selectedClass,
                    decoration: InputDecoration(
                      labelText: 'Class',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: classes.map((c) => DropdownMenuItem(value: c, child: Text('Class $c'))).toList(),
                    onChanged: (v) => setSheet(() => selectedClass = v!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: selectedDiv,
                    decoration: InputDecoration(
                      labelText: 'Division',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: divisions.map((d) => DropdownMenuItem(value: d, child: Text('Div $d'))).toList(),
                    onChanged: (v) => setSheet(() => selectedDiv = v!),
                  ),
                ),
              ]),
              const SizedBox(height: 12),
              TextField(
                controller: subjectCtrl,
                decoration: InputDecoration(
                  labelText: 'Subject',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kAccent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  onPressed: isLoading ? null : () async {
                    if (subjectCtrl.text.trim().isEmpty) return;
                    setSheet(() => isLoading = true);
                    try {
                      await FirebaseFirestore.instance
                          .collection('registrationRequests')
                          .add({
                        'uid': auth.user?.uid,
                        'email': auth.teacherEmail,
                        'name': auth.teacherName,
                        'role': 'teacher_class_addition',
                        'status': 'pending',
                        'newClass': {
                          'class': selectedClass,
                          'division': selectedDiv,
                          'subject': subjectCtrl.text.trim(),
                        },
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                      if (context.mounted) {
                        Navigator.pop(context);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Request sent! Waiting for admin approval.'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      }
                    } catch (e) {
                      setSheet(() => isLoading = false);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Failed to send request.'), backgroundColor: Colors.red),
                        );
                      }
                    }
                  },
                  child: isLoading
                      ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Submit Request', style: TextStyle(color: Colors.white, fontSize: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════
//  COMPONENTS
// ════════════════════════════════════════════════
class _StatCardSimple extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;

  const _StatCardSimple({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13, fontWeight: FontWeight.w500),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '$count',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color),
          ),
        ],
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isOwn;

  const _NoticeCard({required this.data, this.isOwn = false});

  Color _getPriorityColor(String priority) {
    switch (priority) {
      case 'High':
      case 'Urgent':
        return Colors.red;
      case 'Medium':
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  void _confirmDelete(BuildContext context, String docId) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Notice'),
        content: const Text('Are you sure you want to delete this notice?'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final ok = await NoticeService().deleteNotice(docId);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(ok ? 'Notice deleted' : 'Delete failed. Try again.'),
                backgroundColor: ok ? Colors.green : Colors.red,
              ));
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = data['title'] ?? 'Untitled';
    final category = data['category'] ?? 'General';
    final priority = data['priority'] ?? 'Low';
    final hasAttachment = data['attachmentUrl'] != null;
    final createdAt = data['createdAt'] as Timestamp?;
    final dateStr = createdAt != null ? DateFormat('MMM dd, yyyy • hh:mm a').format(createdAt.toDate()) : 'Unknown Date';
    final docId = data['id'] as String? ?? '';
    final createdByName = data['createdByName'] as String? ?? '';
    final pColor = _getPriorityColor(priority);

    // Build target class display from targetClasses list
    final targetClasses = data['targetClasses'] as List?;
    final targetClassStr = targetClasses != null && targetClasses.isNotEmpty
        ? targetClasses.join(', ')
        : (data['targetClass'] ?? 'All Classes');

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: pColor, width: 4)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            final notice = Notice.fromMap(docId, data);
            Navigator.push(context, MaterialPageRoute(builder: (_) => NoticeDetailScreen(notice: notice, isAdmin: false)));
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Top row: category + priority + actions ───
                Row(
                  children: [
                    // Category chip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        category,
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Priority badge
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: pColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: pColor.withOpacity(0.4)),
                      ),
                      child: Text(
                        priority,
                        style: TextStyle(color: pColor, fontSize: 11, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const Spacer(),
                    if (hasAttachment) ...[
                      Icon(Icons.attach_file, size: 14, color: Colors.grey.shade600),
                      const SizedBox(width: 8),
                    ],
                    if (isOwn)
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_vert, size: 18, color: Colors.grey.shade600),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        onSelected: (value) {
                          if (value == 'edit') {
                            final notice = Notice.fromMap(docId, data);
                            Navigator.push(context, MaterialPageRoute(builder: (_) => EditNoticeScreen(notice: notice)));
                          } else if (value == 'delete') {
                            _confirmDelete(context, docId);
                          }
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit, size: 16), SizedBox(width: 8), Text('Edit')])),
                          const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, size: 16, color: Colors.red), SizedBox(width: 8), Text('Delete', style: TextStyle(color: Colors.red))])),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                // ─── Title ───
                Text(
                  title,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),

                // ─── Author name ───
                if (createdByName.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('By: $createdByName', style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
                ],
                const SizedBox(height: 12),

                // ─── Bottom row: date + class tag ───
                Row(
                  children: [
                    Icon(Icons.access_time, size: 14, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Expanded(child: Text(dateStr, style: TextStyle(fontSize: 12, color: Colors.grey.shade600))),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        targetClassStr == 'All' ? 'All Classes' : targetClassStr,
                        style: const TextStyle(fontSize: 11, color: Colors.blue, fontWeight: FontWeight.w600),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';

import 'auth_provider.dart';
import 'login_screen.dart';
import 'notice_model.dart';
import 'notice_detail_screen.dart';
import 'alerts_banner.dart';
import 'theme_provider.dart';

// Parent role accent: indigo-purple (matches admin dashboard)
const _kGrad1 = Color(0xFF1A237E);
const _kGrad2 = Color(0xFF4A148C);
const _kAccent = Color(0xFF1A237E);
const _kBg = Color(0xFFF4F6F9);

class ParentHomeScreen extends StatefulWidget {
  const ParentHomeScreen({super.key});
  @override
  State<ParentHomeScreen> createState() => _ParentHomeScreenState();
}

class _ParentHomeScreenState extends State<ParentHomeScreen> {
  String _catFilter = 'All';
  final _cats = const ['All', 'General', 'Exam', 'Event', 'Holiday', 'Assignment', 'Circular', 'PTM', 'Sports', 'Other'];

  void _logout(BuildContext context, AppAuthProvider auth) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              final nav = Navigator.of(context);
              nav.pop();
              await auth.logout();
              if (mounted) nav.pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
            },
            child: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppAuthProvider>(builder: (context, auth, _) {
      final sel = auth.selectedChild;
      final parentName = auth.parentName.isNotEmpty ? auth.parentName : 'Parent';

      // Show pending/rejected screen instead of dashboard
      if (auth.isPending) return _buildPendingScreen(context, auth, parentName);

      final childName = (sel['childName'] ?? auth.childName).isNotEmpty ? (sel['childName'] ?? auth.childName) : 'Child';
      final childClass = (sel['class'] ?? auth.childClass).isNotEmpty ? (sel['class'] ?? auth.childClass) : '-';
      final childDiv = (sel['division'] ?? auth.childDivision).isNotEmpty ? (sel['division'] ?? auth.childDivision) : '-';

      if (auth.hasMultipleChildren) {
        return _buildTabLayout(context, auth, parentName);
      }
      return _buildSingleChildLayout(context, auth, parentName, childName, childClass, childDiv);
    });
  }

  Widget _buildPendingScreen(BuildContext context, AppAuthProvider auth, String parentName) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: _kGrad1,
        foregroundColor: Colors.white,
        title: const Text('Parent Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Check status',
            onPressed: auth.refreshParentData,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _logout(context, auth),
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
                'Hi $parentName, your registration is awaiting approval from your child\'s class teacher.',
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
                    'Once your class teacher approves your request, you will have full access to notices.',
                    style: TextStyle(fontSize: 13),
                  )),
                ]),
              ),
              const SizedBox(height: 24),
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh Status'),
                onPressed: auth.refreshParentData,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSingleChildLayout(BuildContext ctx, AppAuthProvider auth, String parentName, String childName, String childClass, String childDiv) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: RefreshIndicator(
        color: _kAccent,
        onRefresh: auth.refreshParentData,
        child: CustomScrollView(
          slivers: [
            _buildAppBar(ctx, auth, parentName, childName, childClass, childDiv, tabMode: false),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                child: _buildDashboardContent(childClass, childDiv, auth),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabLayout(BuildContext ctx, AppAuthProvider auth, String parentName) {
    return DefaultTabController(
      length: auth.children.length,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            _buildAppBar(ctx, auth, parentName, '', '', '', tabMode: true),
            SliverPersistentHeader(
              pinned: true,
              delegate: _TabBarDelegate(
                TabBar(
                  isScrollable: auth.children.length > 3,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white60,
                  indicatorColor: Colors.white,
                  indicatorWeight: 3,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.normal, fontSize: 14),
                  tabs: auth.children.map((c) {
                    final name = c['childName']?.isNotEmpty == true ? c['childName']! : 'Child';
                    return Tab(text: name);
                  }).toList(),
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: auth.children.map((child) {
              final cls = child['class']?.isNotEmpty == true ? child['class']! : '-';
              final div = child['division']?.isNotEmpty == true ? child['division']! : '-';
              return RefreshIndicator(
                color: _kAccent,
                onRefresh: auth.refreshParentData,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  child: _buildDashboardContent(cls, div, auth),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardContent(String childClass, String childDiv, AppAuthProvider auth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _statusBar(childClass, childDiv, auth.phone),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            icon: const Icon(Icons.add, size: 16, color: _kAccent),
            label: const Text('Add Child', style: TextStyle(color: _kAccent, fontSize: 13)),
            onPressed: () => _showAddChildSheet(context, auth),
          ),
        ),
        AlertsBanner(),
        const SizedBox(height: 12),
        _sectionHeader('Urgent Notices', Icons.warning_amber_rounded),
        const SizedBox(height: 12),
        _UrgentNoticesSection(className: childClass, division: childDiv),

        const SizedBox(height: 28),
        _sectionHeader('All Notices', Icons.campaign_outlined),
        const SizedBox(height: 12),
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _cats.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final cat = _cats[i];
              final sel = _catFilter == cat;
              return FilterChip(
                label: Text(cat),
                selected: sel,
                onSelected: (v) => setState(() => _catFilter = v ? cat : 'All'),
                backgroundColor: Theme.of(context).cardColor,
                selectedColor: _kAccent,
                checkmarkColor: Colors.white,
                labelStyle: TextStyle(color: sel ? Colors.white : Theme.of(context).textTheme.bodyLarge?.color, fontWeight: sel ? FontWeight.bold : FontWeight.normal, fontSize: 13),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: sel ? _kAccent : Colors.grey.shade300)),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        _AllNoticesSection(className: childClass, division: childDiv, categoryFilter: _catFilter),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _statusBar(String cls, String div, String phone) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.indigo.shade100),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _pill(Icons.school_outlined, 'Class $cls', const Color(0xFF1A237E)),
            const SizedBox(width: 10),
            _pill(Icons.door_front_door_outlined, 'Div $div', Colors.orange),
            if (phone.isNotEmpty) ...[const SizedBox(width: 10), _pill(Icons.phone_outlined, phone, Colors.blue)],
          ],
        ),
      ),
    );
  }

  Widget _pill(IconData icon, String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withOpacity(0.25))),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: color),
      const SizedBox(width: 4),
      Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
    ]),
  );

  Widget _sectionHeader(String title, IconData icon, {int? count}) => Container(
    padding: const EdgeInsets.only(bottom: 8),
    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: Colors.grey.shade200))),
    child: Row(children: [
      Icon(icon, size: 20, color: _kAccent),
      const SizedBox(width: 8),
      Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: _kAccent)),
      if (count != null) ...[
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(color: _kAccent, borderRadius: BorderRadius.circular(10)),
          child: Text('$count', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
        ),
      ],
    ]),
  );

  SliverAppBar _buildAppBar(BuildContext ctx, AppAuthProvider auth, String parentName, String childName, String cls, String div, {bool tabMode = false}) {
    final subtitle = tabMode
        ? 'Parent Dashboard'
        : 'Viewing $childName • Class $cls-$div';
    return SliverAppBar(
      expandedHeight: 140,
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
        if (auth.user != null)
          IconButton(
            tooltip: 'Notifications',
            icon: _UnreadBadge(
              childClass: auth.childClass,
              childDivision: auth.childDivision,
              userId: auth.user!.uid,
            ),
            onPressed: () {},
          ),
        IconButton(icon: const Icon(Icons.logout, color: Colors.white), tooltip: 'Logout', onPressed: () => _logout(ctx, auth)),
      ],
      flexibleSpace: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final top = constraints.biggest.height;
          final isCollapsed = top <= kToolbarHeight + MediaQuery.of(context).padding.top + 20;
          return FlexibleSpaceBar(
            title: isCollapsed ? const Text('Parent Dashboard', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)) : null,
            centerTitle: true,
            background: Container(
              decoration: const BoxDecoration(gradient: LinearGradient(colors: [_kGrad1, _kGrad2], begin: Alignment.topLeft, end: Alignment.bottomRight)),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                  child: Row(children: [
                    CircleAvatar(
                      radius: 35,
                      backgroundColor: Colors.white24,
                      child: Text(parentName[0].toUpperCase(), style: const TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 16),
                    Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Parent Dashboard', style: TextStyle(color: Colors.white70, fontSize: 13, letterSpacing: 1.0)),
                      const SizedBox(height: 4),
                      Text(parentName, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 2),
                      Text(subtitle, style: const TextStyle(color: Colors.white70, fontSize: 13), overflow: TextOverflow.ellipsis),
                    ])),
                  ]),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  void _showAddChildSheet(BuildContext context, AppAuthProvider auth) {
    final nameCtrl = TextEditingController();
    String selectedClass = '1';
    String selectedDiv = 'A';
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
              const Text('Add New Child', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Request will be sent to admin for approval', style: TextStyle(color: Colors.grey, fontSize: 13)),
              const SizedBox(height: 16),
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                  labelText: 'Child Name',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 12),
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
                    if (nameCtrl.text.trim().isEmpty) return;
                    setSheet(() => isLoading = true);
                    try {
                      await FirebaseFirestore.instance
                          .collection('registrationRequests')
                          .add({
                        'uid': auth.user?.uid,
                        'email': auth.user?.email,
                        'name': auth.parentName,
                        'role': 'parent_child_addition',
                        'status': 'pending',
                        'targetClass': selectedClass,
                        'targetDivision': selectedDiv,
                        'newChild': {
                          'childName': nameCtrl.text.trim(),
                          'class': selectedClass,
                          'division': selectedDiv,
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

// ══════════════════════════════════════════════════════
// URGENT NOTICES SECTION
// ══════════════════════════════════════════════════════
class _UrgentNoticesSection extends StatelessWidget {
  final String className;
  final String division;
  const _UrgentNoticesSection({required this.className, required this.division});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('notices').snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const _LoadingCard();
        if (snap.hasError) return const _EmptyCard(icon: Icons.error_outline, message: 'Failed to load notices.');

        final docs = _filterDocs(snap.data?.docs ?? [], className, division).where((d) {
          final p = (d.data() as Map<String, dynamic>)['priority'];
          return p == 'High' || p == 'Urgent';
        }).take(3).toList();

        if (docs.isEmpty) return const _EmptyCard(icon: Icons.check_circle_outline, message: 'No urgent notices right now.');

        return Column(
          children: docs.map((doc) {
            final d = doc.data() as Map<String, dynamic>;
            d['id'] = doc.id;
            return Padding(padding: const EdgeInsets.only(bottom: 10), child: _NoticeCard(data: d));
          }).toList(),
        );
      },
    );
  }
}

// ══════════════════════════════════════════════════════
// ALL NOTICES SECTION
// ══════════════════════════════════════════════════════
class _AllNoticesSection extends StatelessWidget {
  final String className;
  final String division;
  final String categoryFilter;
  const _AllNoticesSection({required this.className, required this.division, required this.categoryFilter});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('notices').snapshots(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) return const _LoadingCard();
        if (snap.hasError) return const _EmptyCard(icon: Icons.error_outline, message: 'Failed to load notices.');

        var docs = _filterDocs(snap.data?.docs ?? [], className, division);

        if (categoryFilter != 'All') {
          docs = docs.where((d) => (d.data() as Map<String, dynamic>)['category'] == categoryFilter).toList();
        }

        // Sort: High first, then by date
        docs.sort((a, b) {
          final aD = a.data() as Map<String, dynamic>;
          final bD = b.data() as Map<String, dynamic>;
          final ap = aD['priority'] == 'High' ? 0 : 1;
          final bp = bD['priority'] == 'High' ? 0 : 1;
          if (ap != bp) return ap.compareTo(bp);
          final at = (aD['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0);
          final bt = (bD['createdAt'] as Timestamp?)?.toDate() ?? DateTime(0);
          return bt.compareTo(at);
        });

        if (docs.isEmpty) return const _EmptyCard(icon: Icons.inbox_outlined, message: 'No notices found for this class.');

        return Column(
          children: docs.map((doc) {
            final d = doc.data() as Map<String, dynamic>;
            d['id'] = doc.id;
            return Padding(padding: const EdgeInsets.only(bottom: 12), child: _NoticeCard(data: d));
          }).toList(),
        );
      },
    );
  }
}


// ══════════════════════════════════════════════════════
// NOTICE CARD (matches teacher_home.dart style exactly)
// ══════════════════════════════════════════════════════
class _NoticeCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _NoticeCard({required this.data});

  Color _pColor(String p) => p == 'High' ? Colors.red : p == 'Medium' ? Colors.orange : Colors.green;
  IconData _catIcon(String c) {
    switch (c) {
      case 'Exam': return Icons.quiz_outlined;
      case 'Event': return Icons.event_outlined;
      case 'Holiday': return Icons.beach_access_outlined;
      case 'Meeting': return Icons.groups_outlined;
      case 'Fee': return Icons.payment_outlined;
      default: return Icons.campaign_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = data['title'] as String? ?? 'Notice';
    final body = (data['body'] ?? data['content']) as String? ?? '';
    final category = data['category'] as String? ?? 'General';
    final priority = data['priority'] as String? ?? 'Low';
    final createdBy = data['createdByName'] as String? ?? data['createdBy'] as String? ?? 'Teacher';
    final ts = data['createdAt'] as Timestamp?;
    final dateStr = ts != null ? DateFormat('MMM dd, yyyy • hh:mm a').format(ts.toDate()) : '';
    final hasAttachment = (data['attachmentUrl'] as String? ?? '').isNotEmpty;
    final pColor = _pColor(priority);

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border(left: BorderSide(color: pColor, width: 4)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            final notice = Notice.fromMap(data['id'] ?? '', data);
            Navigator.push(context, MaterialPageRoute(builder: (_) => NoticeDetailScreen(notice: notice, isAdmin: false)));
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(6)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(_catIcon(category), size: 13, color: _kAccent),
                    const SizedBox(width: 4),
                    Text(category, style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontWeight: FontWeight.bold)),
                  ]),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: pColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: pColor.withOpacity(0.4))),
                  child: Text(priority, style: TextStyle(color: pColor, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
                if (hasAttachment) ...[const SizedBox(width: 8), Icon(Icons.attach_file, size: 16, color: Colors.grey.shade500)],
              ]),
              const SizedBox(height: 10),
              Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 6),
              Text(body, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.4)),
              const SizedBox(height: 12),
              Row(children: [
                Icon(Icons.access_time, size: 13, color: Colors.grey.shade400),
                const SizedBox(width: 4),
                Expanded(child: Text(dateStr, style: TextStyle(fontSize: 12, color: Colors.grey.shade400))),
                Icon(Icons.person_outline, size: 13, color: Colors.grey.shade400),
                const SizedBox(width: 4),
                Text(createdBy, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════
// HELPERS
// ══════════════════════════════════════════════════════
List<QueryDocumentSnapshot> _filterDocs(List<QueryDocumentSnapshot> docs, String className, String division) {
  return docs.where((doc) {
    final d = doc.data() as Map<String, dynamic>;
    
    // Class filter
    final classes = List<String>.from(d['targetClasses'] ?? []);
    final legacyClass = d['targetClass'] as String? ?? '';
    final classMatch = classes.contains(className)
        || classes.contains('All Classes')
        || legacyClass == 'All'
        || legacyClass == className
        || (classes.isEmpty && (legacyClass.isEmpty || legacyClass == 'All'));

    // Division filter
    final divisions = List<String>.from(d['targetDivisions'] ?? []);
    final legacyDiv = d['targetDivision'] as String? ?? 'All';
    final divMatch = divisions.isEmpty || divisions.contains(division) || divisions.contains('All Divisions') || legacyDiv == 'All' || legacyDiv == division;

    return classMatch && divMatch;
  }).toList();
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();
  @override
  Widget build(BuildContext context) => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator(color: _kAccent)));
}

class _EmptyCard extends StatelessWidget {
  final IconData icon;
  final String message;
  const _EmptyCard({required this.icon, required this.message});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 24),
    decoration: BoxDecoration(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2))],
    ),
    child: Column(children: [
      Icon(icon, size: 48, color: Colors.grey.shade300),
      const SizedBox(height: 10),
      Text(message, textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: Colors.grey.shade500)),
    ]),
  );
}

// ══════════════════════════════════════════════════════
// TAB BAR DELEGATE
// ══════════════════════════════════════════════════════
class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;
  const _TabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;
  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return Container(color: _kGrad1, child: tabBar);
  }

  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) => false;
}

class _UnreadBadge extends StatelessWidget {
  final String childClass;
  final String childDivision;
  final String userId;
  const _UnreadBadge({required this.childClass, required this.childDivision, required this.userId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('notices').snapshots(),
      builder: (context, snap) {
        if (!snap.hasData) return const Icon(Icons.notifications_outlined, color: Colors.white);
        final unread = _filterDocs(snap.data!.docs, childClass, childDivision)
            .where((doc) {
              final d = doc.data() as Map<String, dynamic>;
              final readBy = List<String>.from(d['readBy'] ?? []);
              return !readBy.contains(userId);
            }).length;

        return Stack(clipBehavior: Clip.none, children: [
          const Icon(Icons.notifications_outlined, color: Colors.white),
          if (unread > 0)
            Positioned(
              right: -4, top: -4,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                child: Text(
                  unread > 99 ? '99+' : '$unread',
                  style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),
            ),
        ]);
      },
    );
  }
}

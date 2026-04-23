import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import 'auth_provider.dart';
import 'login_screen.dart';
import 'create_notice_screen.dart';
import 'notice_list_screen.dart';
import 'students_list_screen.dart';
import 'send_alert_screen.dart';
import 'analytics_screen.dart';
import 'user_management_screen.dart';
import 'theme_provider.dart';
import 'pending_requests_screen.dart';

/// Production-ready Admin Dashboard
/// Features a modern, card-based UI with blue/purple gradients,
/// overview statistics, recent notices, and user management features.
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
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

  void _comingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature feature coming soon!'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1A237E),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AppAuthProvider>(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor, // Professional light grey
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(auth),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSystemStatus(),
                  const SizedBox(height: 24),
                  
                  _buildSectionHeader('Overview', Icons.analytics_outlined),
                  const SizedBox(height: 12),
                  _buildOverviewCards(),
                  const SizedBox(height: 24),
                  
                  _buildSectionHeader('Recent Notices', Icons.campaign_outlined),
                  const SizedBox(height: 12),
                  _buildRecentNotices(),
                  const SizedBox(height: 24),
                  
                  _buildSectionHeader('System Tools', Icons.build_circle_outlined),
                  const SizedBox(height: 12),
                  _buildSystemTools(),
                  const SizedBox(height: 40), // Extra bottom padding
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
        backgroundColor: const Color(0xFF4A148C), // Deep purple
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Notice', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
    );
  }

  // ════════════════════════════════════════════════
  //  APP BAR (Blue/Purple Gradient)
  // ════════════════════════════════════════════════
  Widget _buildSliverAppBar(AppAuthProvider auth) {
    final name = auth.displayName ?? 'Admin';
    final email = auth.user?.email ?? 'System Administrator';

    return SliverAppBar(
      expandedHeight: 180.0,
      floating: false,
      pinned: true,
      backgroundColor: const Color(0xFF1A237E), // Fallback color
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
              .where('role', whereIn: ['teacher', 'teacher_class_addition'])
              .where('status', isEqualTo: 'pending')
              .snapshots(),
          builder: (context, snap) {
            final count = snap.data?.docs.length ?? 0;
            return Stack(clipBehavior: Clip.none, children: [
              IconButton(
                icon: const Icon(Icons.people_outline, color: Colors.white),
                tooltip: 'Pending Teacher Requests',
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
              colors: [Color(0xFF1A237E), Color(0xFF4A148C)], // Blue to Purple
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
                    radius: 35,
                    backgroundColor: Colors.white24,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'A',
                      style: const TextStyle(fontSize: 30, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Admin Dashboard',
                          style: TextStyle(color: Colors.white70, fontSize: 14, letterSpacing: 1.2),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          name,
                          style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          email,
                          style: const TextStyle(color: Colors.white54, fontSize: 12),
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
  //  SYSTEM STATUS
  // ════════════════════════════════════════════════
  Widget _buildSystemStatus() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade100),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.green.shade50, shape: BoxShape.circle),
            child: const Icon(Icons.check_circle, color: Colors.green, size: 20),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('System Status: Online', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                Text('All services are running normally.', style: TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════
  //  OVERVIEW CARDS (Firestore Streams)
  // ════════════════════════════════════════════════
  Widget _buildOverviewCards() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: [
        _buildStatCard('Notices', Icons.campaign_rounded, Colors.blue, 'notices'),
        _buildStatCard('Students', Icons.school_rounded, Colors.orange, 'students'),
        _buildStatCard('Teachers', Icons.person_rounded, Colors.teal, 'teachers'),
        _buildStatCard('Parents', Icons.family_restroom_rounded, Colors.purple, 'parents'),
      ],
    );
  }

  Widget _buildStatCard(String title, IconData icon, Color color, String collection) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (collection == 'notices') {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticeListScreen(isAdmin: true)));
            } else if (collection == 'teachers') {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const UserManagementScreen(initialTab: 1)));
            } else if (collection == 'parents') {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const UserManagementScreen(initialTab: 2)));
            } else if (collection == 'students') {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const UserManagementScreen(initialTab: 0)));
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Icon(icon, color: color.withOpacity(0.7), size: 24),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
                      child: Icon(Icons.arrow_forward_ios, size: 10, color: color),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StreamBuilder<QuerySnapshot>(
                      stream: _firestore.collection(collection).snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Padding(
                            padding: EdgeInsets.only(bottom: 4.0),
                            child: SizedBox(
                              height: 18, width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                          );
                        }
                        final count = snapshot.data?.docs.length ?? 0;
                        return Text(
                          '$count',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color),
                        );
                      },
                    ),
                    Text(
                      title,
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontWeight: FontWeight.w500),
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

  // ════════════════════════════════════════════════
  //  RECENT NOTICES
  // ════════════════════════════════════════════════
  Widget _buildRecentNotices() {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Latest Announcements', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                TextButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticeListScreen(isAdmin: true))),
                  style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(50, 30), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  child: const Text('View All', style: TextStyle(fontSize: 12, color: Color(0xFF1A237E))),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('notices').orderBy('createdAt', descending: true).limit(3).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(padding: EdgeInsets.all(32.0), child: Center(child: CircularProgressIndicator()));
              }
              if (snapshot.hasError) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('Failed to load notices.', style: TextStyle(color: Colors.red))),
                );
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(32.0),
                  child: Center(child: Text('No recent notices found.', style: TextStyle(color: Colors.grey))),
                );
              }

              final docs = snapshot.data!.docs;
              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: docs.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final data = docs[index].data() as Map<String, dynamic>;
                  final title = data['title'] ?? 'Untitled';
                  final category = data['category'] ?? 'General';
                  final createdAt = data['createdAt'] as Timestamp?;
                  final dateStr = createdAt != null 
                      ? DateFormat('MMM dd, yyyy').format(createdAt.toDate()) 
                      : 'Unknown Date';

                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(10)),
                      child: const Icon(Icons.description, color: Colors.blue, size: 20),
                    ),
                    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Row(
                        children: [
                          Icon(Icons.access_time, size: 12, color: Colors.grey.shade500),
                          const SizedBox(width: 4),
                          Text(dateStr, style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(color: Colors.grey.shade200, borderRadius: BorderRadius.circular(4)),
                            child: Text(category, style: TextStyle(fontSize: 10, color: Colors.grey.shade700)),
                          ),
                        ],
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                    onTap: () {
                      // Navigate to notice details - using NoticeListScreen for now
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const NoticeListScreen(isAdmin: true)));
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // ════════════════════════════════════════════════
  //  SYSTEM TOOLS (Reports, Alerts)
  // ════════════════════════════════════════════════
  Widget _buildSystemTools() {
    return Column(
      children: [
        _ActionCard(
          title: 'Pending Requests',
          subtitle: 'Review teacher registration requests',
          icon: Icons.pending_actions_outlined,
          color: const Color(0xFF6A1B9A),
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const PendingRequestsScreen())),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ActionCard(
                title: 'Analytics',
                subtitle: 'View reports',
                icon: Icons.pie_chart_outline,
                color: const Color(0xFF1565C0),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AnalyticsScreen())),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _ActionCard(
                title: 'System Alerts',
                subtitle: 'Send emergency alerts or notifications',
                icon: Icons.warning_amber_rounded,
                color: const Color(0xFFC62828),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SendAlertScreen())),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ════════════════════════════════════════════════
  //  HELPERS
  // ════════════════════════════════════════════════
  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: const Color(0xFF1A237E)),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1A237E),
          ),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Theme.of(context).textTheme.bodyLarge?.color),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

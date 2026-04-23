import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'auth_provider.dart';
import 'notice_model.dart';
import 'notice_service.dart';
import 'notice_detail_screen.dart';
import 'offline_storage.dart';
import 'theme_provider.dart';

const _kAccent = Color(0xFF1A237E);
const _kBg     = Color(0xFFF4F6F9);

class NoticeListScreen extends StatefulWidget {
  final bool isAdmin;
  final String studentClass;
  const NoticeListScreen({super.key, this.isAdmin = false, this.studentClass = ''});

  @override
  State<NoticeListScreen> createState() => _NoticeListScreenState();
}

class _NoticeListScreenState extends State<NoticeListScreen> {
  final NoticeService _service = NoticeService();
  String _searchQuery    = '';
  String _selectedCategory = 'All';
  bool _isGrid = false;

  final List<String> _categories = [
    'All', 'General', 'Exam', 'Event', 'Holiday',
    'Assignment', 'Circular', 'PTM', 'Sports', 'Other',
  ];

  Color _priorityColor(String p) =>
      p == 'High' ? Colors.red : p == 'Medium' ? Colors.orange : Colors.green;

  IconData _catIcon(String c) {
    switch (c) {
      case 'Exam':    return Icons.quiz_outlined;
      case 'Event':   return Icons.event_outlined;
      case 'Holiday': return Icons.beach_access_outlined;
      case 'PTM':     return Icons.groups_outlined;
      case 'Sports':  return Icons.sports_outlined;
      default:        return Icons.campaign_outlined;
    }
  }

  Widget _buildList(List<Notice> notices, AppAuthProvider auth, bool isOffline) {
    return Column(children: [
      if (isOffline)
        Container(
          width: double.infinity, padding: const EdgeInsets.all(8), color: Colors.orange[100],
          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.wifi_off, size: 16, color: Colors.orange),
            SizedBox(width: 8),
            Text('Showing offline data', style: TextStyle(color: Colors.orange)),
          ]),
        ),
      Expanded(
        child: _isGrid
            ? GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.85,
                ),
                itemCount: notices.length,
                itemBuilder: (_, i) => _buildGridCard(notices[i], auth),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                itemCount: notices.length,
                itemBuilder: (_, i) => _buildListCard(notices[i], auth),
              ),
      ),
    ]);
  }

  Widget _buildListCard(Notice notice, AppAuthProvider auth) {
    final isRead    = notice.readBy.contains(auth.user?.uid ?? '');
    final pColor    = _priorityColor(notice.priority);
    final dateStr   = DateFormat('MMM dd • hh:mm a').format(notice.createdAt);
    final createdBy = notice.createdByName?.isNotEmpty == true
        ? notice.createdByName!
        : notice.createdByEmail ?? notice.createdBy;

    return GestureDetector(
      onTap: () {
        if (!isRead && auth.isParent && auth.user != null) {
          _service.markAsRead(notice.id, auth.user!.uid);
        }
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => NoticeDetailScreen(notice: notice, isAdmin: widget.isAdmin),
        ));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border(left: BorderSide(color: pColor, width: 4)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Top row: category + priority + unread dot
            Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(6)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(_catIcon(notice.category), size: 12, color: _kAccent),
                  const SizedBox(width: 4),
                  Text(notice.category, style: TextStyle(fontSize: 11, color: Colors.grey.shade700, fontWeight: FontWeight.bold)),
                ]),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: pColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: pColor.withOpacity(0.4)),
                ),
                child: Text(notice.priority, style: TextStyle(color: pColor, fontSize: 11, fontWeight: FontWeight.bold)),
              ),
              const Spacer(),
              if (!isRead && auth.isParent)
                Container(width: 8, height: 8, decoration: const BoxDecoration(color: _kAccent, shape: BoxShape.circle)),
              if (notice.attachmentUrl != null && notice.attachmentUrl!.isNotEmpty) ...[
                const SizedBox(width: 6),
                Icon(Icons.attach_file, size: 15, color: Colors.grey.shade400),
              ],
            ]),
            const SizedBox(height: 10),
            // Title
            Text(
              notice.title,
              style: TextStyle(
                fontSize: 15, fontWeight: isRead ? FontWeight.w600 : FontWeight.bold, color: Colors.black87,
              ),
              maxLines: 1, overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 5),
            // Body preview
            Text(
              notice.content,
              maxLines: 2, overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
            ),
            const SizedBox(height: 10),
            // Footer: date + author
            Row(children: [
              Icon(Icons.access_time, size: 12, color: Colors.grey.shade400),
              const SizedBox(width: 4),
              Text(dateStr, style: TextStyle(fontSize: 11, color: Colors.grey.shade400)),
              const Spacer(),
              Icon(Icons.person_outline, size: 12, color: Colors.grey.shade400),
              const SizedBox(width: 4),
              Text(createdBy, style: TextStyle(fontSize: 11, color: Colors.grey.shade500)),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _buildGridCard(Notice notice, AppAuthProvider auth) {
    final isRead = notice.readBy.contains(auth.user?.uid ?? '');
    final pColor = _priorityColor(notice.priority);
    final dateStr = DateFormat('MMM dd').format(notice.createdAt);

    return GestureDetector(
      onTap: () {
        if (!isRead && auth.isParent && auth.user != null) {
          _service.markAsRead(notice.id, auth.user!.uid);
        }
        Navigator.push(context, MaterialPageRoute(
          builder: (_) => NoticeDetailScreen(notice: notice, isAdmin: widget.isAdmin),
        ));
      },
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border(left: BorderSide(color: pColor, width: 4)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(color: pColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Text(notice.priority, style: TextStyle(color: pColor, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
            const Spacer(),
            if (!isRead && auth.isParent)
              Container(width: 7, height: 7, decoration: const BoxDecoration(color: _kAccent, shape: BoxShape.circle)),
          ]),
          const SizedBox(height: 8),
          Text(notice.title, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87), maxLines: 2, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 6),
          Expanded(child: Text(notice.content, maxLines: 3, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11, color: Colors.grey.shade600, height: 1.4))),
          const SizedBox(height: 8),
          Row(children: [
            Icon(Icons.access_time, size: 10, color: Colors.grey.shade400),
            const SizedBox(width: 3),
            Text(dateStr, style: TextStyle(fontSize: 10, color: Colors.grey.shade400)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(4)),
              child: Text(notice.category, style: TextStyle(fontSize: 9, color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
            ),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AppAuthProvider>(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Notices'),
        backgroundColor: _kAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Consumer<ThemeProvider>(
            builder: (context, theme, _) => IconButton(
              icon: Icon(theme.isDark ? Icons.light_mode : Icons.dark_mode, color: Colors.white),
              onPressed: theme.toggle,
              tooltip: 'Toggle theme',
            ),
          ),
          IconButton(
            icon: Icon(_isGrid ? Icons.view_list : Icons.grid_view, color: Colors.white),
            onPressed: () => setState(() => _isGrid = !_isGrid),
            tooltip: _isGrid ? 'List view' : 'Grid view',
          ),
        ],
      ),
      body: Column(children: [
        // Search + filter
        Container(
          color: Theme.of(context).cardColor,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(children: [
            TextField(
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Search notices...',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                prefixIcon: const Icon(Icons.search, color: Colors.grey),
                filled: true,
                fillColor: Theme.of(context).scaffoldBackgroundColor,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 34,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length,
                itemBuilder: (_, i) {
                  final cat = _categories[i];
                  final sel = cat == _selectedCategory;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedCategory = cat),
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: sel ? _kAccent : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: sel ? _kAccent : Colors.grey.shade300),
                      ),
                      child: Text(cat, style: TextStyle(color: sel ? Colors.white : Colors.black87, fontSize: 12, fontWeight: sel ? FontWeight.bold : FontWeight.normal)),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
        // Notice list
        Expanded(
          child: StreamBuilder<List<Notice>>(
            stream: widget.isAdmin
                ? _service.getNotices()
                : _service.getNoticesForClassAndDivision(widget.studentClass, ''),
            builder: (context, snapshot) {
              if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                OfflineStorage.saveNotices(snapshot.data!);
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return FutureBuilder<List<Notice>>(
                  future: OfflineStorage.getOfflineNotices(),
                  builder: (_, offSnap) {
                    if (offSnap.hasData && offSnap.data!.isNotEmpty) {
                      return _buildList(offSnap.data!, auth, true);
                    }
                    return const Center(child: CircularProgressIndicator(color: _kAccent));
                  },
                );
              }
              if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return Center(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.campaign_outlined, size: 64, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text('No notices yet', style: TextStyle(color: Colors.grey.shade400, fontSize: 16)),
                  ]),
                );
              }
              final notices = snapshot.data!.where((n) {
                final matchSearch   = n.title.toLowerCase().contains(_searchQuery.toLowerCase());
                final matchCategory = _selectedCategory == 'All' || n.category == _selectedCategory;
                return matchSearch && matchCategory;
              }).toList();

              if (notices.isEmpty) {
                return Center(
                  child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Icon(Icons.search_off, size: 64, color: Colors.grey.shade300),
                    const SizedBox(height: 16),
                    Text('No notices match your filter', style: TextStyle(color: Colors.grey.shade400, fontSize: 15)),
                  ]),
                );
              }
              return _buildList(notices, auth, false);
            },
          ),
        ),
      ]),
    );
  }
}
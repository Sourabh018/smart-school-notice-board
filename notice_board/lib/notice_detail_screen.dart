import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'auth_provider.dart';
import 'notice_model.dart';
import 'notice_service.dart';
import 'edit_notice_screen.dart';

class NoticeDetailScreen extends StatefulWidget {
  final Notice notice;
  final bool isAdmin;

  const NoticeDetailScreen({
    super.key,
    required this.notice,
    this.isAdmin = false,
  });

  @override
  State<NoticeDetailScreen> createState() => _NoticeDetailScreenState();
}

class _NoticeDetailScreenState extends State<NoticeDetailScreen> {
  final NoticeService _service = NoticeService();

  @override
  void initState() {
    super.initState();
    _markReadIfParent();
  }

  Future<void> _markReadIfParent() async {
    final auth = Provider.of<AppAuthProvider>(context, listen: false);
    // Only count read for parents (not admin, not teacher, not notice creator)
    if (!auth.isParent) return;
    if (auth.user == null) return;
    await _service.markAsRead(widget.notice.id, auth.user!.uid);
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AppAuthProvider>(context, listen: false);
    final isAdminOrTeacher = auth.isAdmin || auth.isTeacher;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notice Detail'),
        backgroundColor: const Color(0xFF1A237E),
        foregroundColor: Colors.white,
        actions: [
          if (widget.isAdmin || auth.isTeacher && widget.notice.createdBy == auth.user?.uid) ...[
            IconButton(
              icon: const Icon(Icons.edit),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => EditNoticeScreen(notice: widget.notice)),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Delete Notice'),
                    content: const Text('Are you sure you want to delete this notice?'),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                      TextButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: const Text('Delete', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
                if (confirm == true) {
                  final ok = await _service.deleteNotice(widget.notice.id);
                  if (!context.mounted) return;
                  if (ok) {
                    Navigator.pop(context);
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Delete failed. Try again.'), backgroundColor: Colors.red),
                    );
                  }
                }
              },
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Category + Priority row
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: Colors.indigo.withOpacity(0.2), borderRadius: BorderRadius.circular(10)),
                      child: Text(widget.notice.category, style: const TextStyle(color: Colors.indigo, fontSize: 12)),
                    ),
                    const SizedBox(width: 8),
                    _PriorityBadge(priority: widget.notice.priority),
                  ]),
                  const SizedBox(height: 12),
                  Text(widget.notice.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Row(children: [
                    const Icon(Icons.person_outline, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      // Show name, fallback to email, fallback to uid
                      widget.notice.createdByName?.isNotEmpty == true
                          ? widget.notice.createdByName!
                          : widget.notice.createdByEmail?.isNotEmpty == true
                              ? widget.notice.createdByEmail!
                              : widget.notice.createdBy,
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                    const SizedBox(width: 12),
                    const Icon(Icons.access_time, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                      '${widget.notice.createdAt.day}/${widget.notice.createdAt.month}/${widget.notice.createdAt.year}',
                      style: const TextStyle(color: Colors.grey, fontSize: 12),
                    ),
                  ]),
                  // Target classes row
                  if (widget.notice.targetClasses.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Row(children: [
                      const Icon(Icons.school_outlined, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          widget.notice.targetClasses.join(', '),
                          style: const TextStyle(color: Colors.grey, fontSize: 12),
                        ),
                      ),
                    ]),
                  ],
                  const Divider(height: 24),
                  Text(widget.notice.content, style: const TextStyle(fontSize: 15, height: 1.6)),
                ],
              ),
            ),
            // Attachment
            if (widget.notice.attachmentUrl != null && widget.notice.attachmentUrl!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Attachment', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 10),
                    if (widget.notice.attachmentType == 'image')
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          widget.notice.attachmentUrl!,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          loadingBuilder: (context, child, progress) =>
                              progress == null ? child : const Center(child: CircularProgressIndicator()),
                          errorBuilder: (_, __, ___) => const Text('Failed to load image'),
                        ),
                      )
                    else
                      GestureDetector(
                        onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Document: ${widget.notice.attachmentName ?? 'file'}')),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(color: Colors.indigo.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                          child: Row(children: [
                            const Icon(Icons.picture_as_pdf, color: Colors.red, size: 28),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(widget.notice.attachmentName ?? 'Document',
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                    overflow: TextOverflow.ellipsis),
                                const Text('Tap to view', style: TextStyle(color: Colors.grey, fontSize: 12)),
                              ]),
                            ),
                            const Icon(Icons.open_in_new, color: Colors.indigo, size: 18),
                          ]),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            // Read count — only show for admin/teacher, but exclude own views
            if (isAdminOrTeacher) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(12)),
                child: Row(children: [
                  const Icon(Icons.remove_red_eye_outlined, color: Colors.indigo, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    '${widget.notice.readBy.length} parent${widget.notice.readBy.length == 1 ? '' : 's'} read this',
                    style: const TextStyle(color: Colors.indigo),
                  ),
                ]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PriorityBadge extends StatelessWidget {
  final String priority;
  const _PriorityBadge({required this.priority});

  Color get _color => priority == 'High' ? Colors.red : priority == 'Medium' ? Colors.orange : Colors.green;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: _color.withOpacity(0.1),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: _color.withOpacity(0.4)),
    ),
    child: Text(priority, style: TextStyle(color: _color, fontSize: 11, fontWeight: FontWeight.bold)),
  );
}
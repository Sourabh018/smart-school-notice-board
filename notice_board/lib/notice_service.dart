import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'notice_model.dart';

class NoticeService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Get all notices as stream (real-time)
  Stream<List<Notice>> getNotices() {
    return _firestore
        .collection('notices')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Notice.fromMap(doc.id, doc.data()))
            .where((n) => !n.isExpired)
            .toList());
  }

  // Get notices filtered by class and division
  Stream<List<Notice>> getNoticesForClassAndDivision(
      String studentClass, String division) {
    return _firestore
        .collection('notices')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Notice.fromMap(doc.id, doc.data()))
            .where((notice) {
              // Class filter
              final classMatch = studentClass.isEmpty ||
                  notice.targetClasses.isEmpty ||
                  notice.targetClasses.contains(studentClass) ||
                  notice.targetClasses.contains('All Classes');

              // Division filter
              final divMatch = division.isEmpty ||
                  notice.targetDivisions.isEmpty ||
                  notice.targetDivisions.contains(division) ||
                  notice.targetDivisions.contains('All Divisions');

              return classMatch && divMatch;
            })
            .where((n) => !n.isExpired)
            .toList());
  }

  // Upload attachment to Firebase Storage
  Future<Map<String, String>?> uploadAttachment(
      File file, String fileName) async {
    try {
      final ext = fileName.split('.').last.toLowerCase();
      final type =
          ['jpg', 'jpeg', 'png', 'gif'].contains(ext) ? 'image' : 'document';
      final ref = _storage.ref().child(
          'attachments/${DateTime.now().millisecondsSinceEpoch}_$fileName');
      await ref.putFile(file);
      final url = await ref.getDownloadURL();
      return {'url': url, 'type': type, 'name': fileName};
    } catch (e) {
      return null;
    }
  }

  // Create a new notice
  Future<bool> createNotice({
    required String title,
    required String content,
    required String category,
    required String createdByUid,
    String createdByEmail = '',
    String createdByName = '',
    String? attachmentUrl,
    String? attachmentType,
    String? attachmentName,
    String priority = 'Low',
    List<String> targetClasses = const [],
    List<String> targetDivisions = const [],
    DateTime? expiresAt,
  }) async {
    try {
      await _firestore.collection('notices').add({
        'title': title,
        'content': content,
        'category': category,
        'createdBy': createdByUid,
        'createdByEmail': createdByEmail,
        'createdByName': createdByName,
        'createdAt': FieldValue.serverTimestamp(),
        'readBy': [],
        'attachmentUrl': attachmentUrl,
        'attachmentType': attachmentType,
        'attachmentName': attachmentName,
        'priority': priority,
        'targetClasses': targetClasses,
        'targetDivisions': targetDivisions,
        'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt) : null,
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  // Mark notice as read by user
  Future<void> markAsRead(String noticeId, String userId) async {
    try {
      await _firestore.collection('notices').doc(noticeId).update({
        'readBy': FieldValue.arrayUnion([userId]),
      });
    } catch (_) {}
  }

  // Delete a notice
  Future<bool> deleteNotice(String noticeId) async {
    try {
      await _firestore.collection('notices').doc(noticeId).delete();
      return true;
    } catch (e) {
      return false;
    }
  }

  // Update a notice
  Future<bool> updateNotice({
    required String noticeId,
    required String title,
    required String content,
    required String category,
    DateTime? expiresAt,
  }) async {
    try {
      await _firestore.collection('notices').doc(noticeId).update({
        'title': title,
        'content': content,
        'category': category,
        'expiresAt': expiresAt != null ? Timestamp.fromDate(expiresAt) : null,
      });
      return true;
    } catch (e) {
      return false;
    }
  }
}
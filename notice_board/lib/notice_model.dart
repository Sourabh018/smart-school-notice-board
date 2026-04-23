class Notice {
  final String id;
  final String title;
  final String content;
  final String category;
  final String priority;
  final String createdBy;
  final String? createdByName;
  final String? createdByEmail;
  final DateTime createdAt;
  final List<String> readBy;
  final String? attachmentUrl;
  final String? attachmentType;
  final String? attachmentName;
  final List<String> targetClasses;
  final List<String> targetDivisions;
  final DateTime? expiresAt;

  Notice({
    required this.id,
    required this.title,
    required this.content,
    required this.category,
    this.priority = 'Low',
    required this.createdBy,
    this.createdByName,
    this.createdByEmail,
    required this.createdAt,
    required this.readBy,
    this.attachmentUrl,
    this.attachmentType,
    this.attachmentName,
    this.targetClasses = const [],
    this.targetDivisions = const [],
    this.expiresAt,
  });

  factory Notice.fromMap(String id, Map<String, dynamic> map) {
    return Notice(
      id: id,
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      category: map['category'] ?? 'General',
      priority: map['priority'] ?? 'Low',
      createdBy: map['createdBy'] ?? '',
      createdByName: map['createdByName'],
      createdByEmail: map['createdByEmail'],
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as dynamic).toDate()
          : DateTime.now(),
      readBy: List<String>.from(map['readBy'] ?? []),
      attachmentUrl: map['attachmentUrl'],
      attachmentType: map['attachmentType'],
      attachmentName: map['attachmentName'],
      targetClasses: List<String>.from(map['targetClasses'] ?? []),
      targetDivisions: List<String>.from(map['targetDivisions'] ?? []),
      expiresAt: map['expiresAt'] != null
          ? (map['expiresAt'] as dynamic).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'content': content,
      'category': category,
      'priority': priority,
      'createdBy': createdBy,
      'createdByName': createdByName,
      'createdByEmail': createdByEmail,
      'createdAt': createdAt,
      'readBy': readBy,
      'attachmentUrl': attachmentUrl,
      'attachmentType': attachmentType,
      'attachmentName': attachmentName,
      'targetClasses': targetClasses,
      'targetDivisions': targetDivisions,
      'expiresAt': expiresAt,
    };
  }

  bool get isExpired =>
      expiresAt != null && DateTime.now().isAfter(expiresAt!);
}
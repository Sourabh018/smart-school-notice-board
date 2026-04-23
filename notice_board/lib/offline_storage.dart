import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'notice_model.dart';

class OfflineStorage {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  static Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'notices.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE notices(
            id TEXT PRIMARY KEY,
            title TEXT,
            content TEXT,
            category TEXT,
            createdBy TEXT,
            createdAt TEXT,
            readBy TEXT
          )
        ''');
      },
    );
  }

  // Save notices locally
  static Future<void> saveNotices(List<Notice> notices) async {
    final db = await database;
    final batch = db.batch();
    for (final notice in notices) {
      batch.insert(
        'notices',
        {
          'id': notice.id,
          'title': notice.title,
          'content': notice.content,
          'category': notice.category,
          'createdBy': notice.createdBy,
          'createdAt': notice.createdAt.toIso8601String(),
          'readBy': notice.readBy.join(','),
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit();
  }

  // Get notices from local DB
  static Future<List<Notice>> getOfflineNotices() async {
    final db = await database;
    final maps = await db.query('notices', orderBy: 'createdAt DESC');
    return maps.map((map) {
      return Notice(
        id: map['id'] as String,
        title: map['title'] as String,
        content: map['content'] as String,
        category: map['category'] as String,
        createdBy: map['createdBy'] as String,
        createdAt: DateTime.parse(map['createdAt'] as String),
        readBy: (map['readBy'] as String).isEmpty
            ? []
            : (map['readBy'] as String).split(','),
      );
    }).toList();
  }

  // Clear all notices
  static Future<void> clearNotices() async {
    final db = await database;
    await db.delete('notices');
  }
}
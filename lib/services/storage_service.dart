import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../constants/app_constants.dart';
import '../models/spot.dart';

/// 本地存储服务
class StorageService {
  static Database? _database;
  static Completer<Database>? _completer;

  Future<Database> get database async {
    if (_database != null) return _database!;

    // 使用 Completer 防止并发初始化导致的竞态条件
    if (_completer != null) {
      return _completer!.future;
    }

    _completer = Completer<Database>();
    try {
      _database = await _initDatabase();
      _completer!.complete(_database!);
    } catch (e) {
      _completer!.completeError(e);
      _completer = null;
      rethrow;
    }
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, AppConstants.dbName);

    return await openDatabase(
      path,
      version: AppConstants.dbVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE spots (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        latitude REAL NOT NULL,
        longitude REAL NOT NULL,
        image_path TEXT NOT NULL,
        analysis_image_path TEXT,
        notes TEXT,
        score REAL,
        recommendations TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT
      )
    ''');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // 处理数据库升级
  }

  // 钓点 CRUD 操作
  Future<void> insertSpot(Spot spot) async {
    final db = await database;
    await db.insert(
      'spots',
      spot.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Spot>> getAllSpots() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'spots',
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => Spot.fromMap(maps[i]));
  }

  Future<Spot?> getSpotById(String id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'spots',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Spot.fromMap(maps.first);
  }

  Future<void> updateSpot(Spot spot) async {
    final db = await database;
    await db.update(
      'spots',
      spot.toMap(),
      where: 'id = ?',
      whereArgs: [spot.id],
    );
  }

  Future<void> deleteSpot(String id) async {
    final db = await database;
    await db.delete(
      'spots',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Spot>> searchSpots(String query) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'spots',
      where: 'name LIKE ? OR notes LIKE ?',
      whereArgs: ['%$query%', '%$query%'],
      orderBy: 'created_at DESC',
    );
    return List.generate(maps.length, (i) => Spot.fromMap(maps[i]));
  }
}

import 'dart:async';

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  DatabaseHelper._init();

  Stream<void> get changes => _changes.stream;

  void notifyChanged() {
    _changes.add(null);
  }

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('pokedex.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE pokemons (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        height INTEGER,
        weight INTEGER,
        hp INTEGER,
        attack INTEGER,
        defense INTEGER,
        special_attack INTEGER,
        special_defense INTEGER,
        speed INTEGER,
        raw_json TEXT NOT NULL
        )
    ''');

    await db.execute('''
      CREATE TABLE favorites (
        pokemon_id TEXT PRIMARY KEY,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE trivia_score (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        score INTEGER NOT NULL,
        total_question INTEGER NOT NULL,
        date TEXT NOT NULL
      )
    ''');

    await _createPokemonDetailsTable(db);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createPokemonDetailsTable(db);
    }
  }

  Future<void> _createPokemonDetailsTable(Database db) async {
    await db.execute('''
      CREATE TABLE pokemon_details (
        pokemon_id TEXT PRIMARY KEY,
        detail_json TEXT NOT NULL
      )
    ''');
  }

  Future close() async {
    final db = await instance.database;
    db.close();
  }
}

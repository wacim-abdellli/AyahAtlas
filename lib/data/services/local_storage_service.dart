import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../domain/models/quran_models.dart';

abstract class LocalStorageService {
  Future<Map<String, String>> loadAllSettings();
  Future<void> saveSetting(String key, String value);

  Future<Map<String, SectionProgress>> loadAllProgress();
  Future<void> saveProgress(SectionProgress progress);

  Future<Map<String, FsrsCardState>> loadAllSchedules();
  Future<void> saveSchedule(FsrsCardState schedule);

  Future<void> appendRecallHistory({
    required int surahNumber,
    required String branchId,
    required String editionId,
    required RecallRating rating,
    required double accuracy,
    required int peekCount,
    required DateTime createdAt,
  });

  Future<void> clearAllLearnerData();
}

/// Real offline SQLite persistence engine for Android & iOS.
class SqliteLocalStorageService implements LocalStorageService {
  static const _dbName = 'ayahatlas_local_v1.db';
  Database? _db;

  Future<Database> _open() async {
    if (_db != null) return _db!;
    final dbPath = p.join(await getDatabasesPath(), _dbName);
    _db = await openDatabase(
      dbPath,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE app_settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE branch_progress (
            edition_id TEXT NOT NULL,
            surah_number INTEGER NOT NULL,
            branch_id TEXT NOT NULL,
            title_ar TEXT NOT NULL,
            status TEXT NOT NULL,
            objective_accuracy_avg REAL NOT NULL,
            attempts INTEGER NOT NULL,
            last_practiced_at TEXT NOT NULL,
            PRIMARY KEY (edition_id, surah_number, branch_id)
          )
        ''');
        await db.execute('''
          CREATE TABLE fsrs_schedules (
            target_id TEXT PRIMARY KEY,
            surah_number INTEGER NOT NULL,
            branch_id TEXT NOT NULL,
            title_ar TEXT NOT NULL,
            stability REAL NOT NULL,
            difficulty REAL NOT NULL,
            reps INTEGER NOT NULL,
            lapses INTEGER NOT NULL,
            state TEXT NOT NULL,
            due_at TEXT NOT NULL,
            last_review_at TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE recall_history (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            surah_number INTEGER NOT NULL,
            branch_id TEXT NOT NULL,
            edition_id TEXT NOT NULL,
            rating TEXT NOT NULL,
            accuracy REAL NOT NULL,
            peek_count INTEGER NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );
    return _db!;
  }

  @override
  Future<Map<String, String>> loadAllSettings() async {
    final db = await _open();
    final rows = await db.query('app_settings');
    return {for (final r in rows) r['key'] as String: r['value'] as String};
  }

  @override
  Future<void> saveSetting(String key, String value) async {
    final db = await _open();
    await db.insert(
      'app_settings',
      {'key': key, 'value': value, 'updated_at': DateTime.now().toUtc().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<Map<String, SectionProgress>> loadAllProgress() async {
    final db = await _open();
    final rows = await db.query('branch_progress');
    final out = <String, SectionProgress>{};
    for (final r in rows) {
      final ed = r['edition_id'] as String;
      final surah = r['surah_number'] as int;
      final branch = r['branch_id'] as String;
      final statusName = r['status'] as String;
      final status = MasteryStatus.values.firstWhere(
        (m) => m.name == statusName,
        orElse: () => MasteryStatus.currentlyLearning,
      );
      out['$ed:$surah:$branch'] = SectionProgress(
        surahNumber: surah,
        branchId: branch,
        titleAr: r['title_ar'] as String,
        editionId: ed,
        status: status,
        objectiveAccuracyAvg: (r['objective_accuracy_avg'] as num).toDouble(),
        attempts: r['attempts'] as int,
        lastPracticedAt: DateTime.parse(r['last_practiced_at'] as String),
      );
    }
    return out;
  }

  @override
  Future<void> saveProgress(SectionProgress progress) async {
    final db = await _open();
    await db.insert(
      'branch_progress',
      {
        'edition_id': progress.editionId,
        'surah_number': progress.surahNumber,
        'branch_id': progress.branchId,
        'title_ar': progress.titleAr,
        'status': progress.status.name,
        'objective_accuracy_avg': progress.objectiveAccuracyAvg,
        'attempts': progress.attempts,
        'last_practiced_at': progress.lastPracticedAt.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<Map<String, FsrsCardState>> loadAllSchedules() async {
    final db = await _open();
    final rows = await db.query('fsrs_schedules');
    final out = <String, FsrsCardState>{};
    for (final r in rows) {
      final id = r['target_id'] as String;
      out[id] = FsrsCardState(
        targetId: id,
        surahNumber: r['surah_number'] as int,
        branchId: r['branch_id'] as String,
        titleAr: r['title_ar'] as String,
        stability: (r['stability'] as num).toDouble(),
        difficulty: (r['difficulty'] as num).toDouble(),
        reps: r['reps'] as int,
        lapses: r['lapses'] as int,
        state: r['state'] as String,
        dueAt: DateTime.parse(r['due_at'] as String),
        lastReviewAt: r['last_review_at'] != null
            ? DateTime.parse(r['last_review_at'] as String)
            : null,
      );
    }
    return out;
  }

  @override
  Future<void> saveSchedule(FsrsCardState schedule) async {
    final db = await _open();
    await db.insert(
      'fsrs_schedules',
      {
        'target_id': schedule.targetId,
        'surah_number': schedule.surahNumber,
        'branch_id': schedule.branchId,
        'title_ar': schedule.titleAr,
        'stability': schedule.stability,
        'difficulty': schedule.difficulty,
        'reps': schedule.reps,
        'lapses': schedule.lapses,
        'state': schedule.state,
        'due_at': schedule.dueAt.toUtc().toIso8601String(),
        'last_review_at': schedule.lastReviewAt?.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> appendRecallHistory({
    required int surahNumber,
    required String branchId,
    required String editionId,
    required RecallRating rating,
    required double accuracy,
    required int peekCount,
    required DateTime createdAt,
  }) async {
    final db = await _open();
    await db.insert('recall_history', {
      'surah_number': surahNumber,
      'branch_id': branchId,
      'edition_id': editionId,
      'rating': rating.name,
      'accuracy': accuracy,
      'peek_count': peekCount,
      'created_at': createdAt.toUtc().toIso8601String(),
    });
  }

  @override
  Future<void> clearAllLearnerData() async {
    final db = await _open();
    await db.transaction((tx) async {
      await tx.delete('branch_progress');
      await tx.delete('fsrs_schedules');
      await tx.delete('recall_history');
      await tx.delete('app_settings');
    });
  }
}

/// Fast deterministic in-memory storage adapter for unit/widget tests.
class InMemoryLocalStorageService implements LocalStorageService {
  final Map<String, String> settings = {};
  final Map<String, SectionProgress> progress = {};
  final Map<String, FsrsCardState> schedules = {};
  final List<Map<String, dynamic>> history = [];

  @override
  Future<Map<String, String>> loadAllSettings() async => Map.of(settings);

  @override
  Future<void> saveSetting(String key, String value) async => settings[key] = value;

  @override
  Future<Map<String, SectionProgress>> loadAllProgress() async => Map.of(progress);

  @override
  Future<void> saveProgress(SectionProgress p) async =>
      progress['${p.editionId}:${p.surahNumber}:${p.branchId}'] = p;

  @override
  Future<Map<String, FsrsCardState>> loadAllSchedules() async => Map.of(schedules);

  @override
  Future<void> saveSchedule(FsrsCardState s) async => schedules[s.targetId] = s;

  @override
  Future<void> appendRecallHistory({
    required int surahNumber,
    required String branchId,
    required String editionId,
    required RecallRating rating,
    required double accuracy,
    required int peekCount,
    required DateTime createdAt,
  }) async {
    history.add({
      'surah_number': surahNumber,
      'branch_id': branchId,
      'edition_id': editionId,
      'rating': rating.name,
      'accuracy': accuracy,
      'peek_count': peekCount,
      'created_at': createdAt.toIso8601String(),
    });
  }

  @override
  Future<void> clearAllLearnerData() async {
    settings.clear();
    progress.clear();
    schedules.clear();
    history.clear();
  }
}

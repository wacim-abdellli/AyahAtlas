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

  Future<Map<String, ReadingPosition>> loadAllReadingPositions();
  Future<void> saveReadingPosition(ReadingPosition position);

  Future<List<BookmarkEntry>> loadAllBookmarks();
  Future<void> saveBookmark(BookmarkEntry bookmark);
  Future<void> deleteBookmark(String id);

  Future<List<QuizResult>> loadAllQuizResults();
  Future<void> saveQuizResult(QuizResult result);

  Future<Set<int>> loadFavoriteReciters();
  Future<void> setFavoriteReciters(Set<int> readIds);

  Future<void> clearAllLearnerData();
}

/// Real offline SQLite persistence engine for Android & iOS.
class SqliteLocalStorageService implements LocalStorageService {
  static const _dbName = 'ayahatlas_local_v1.db';
  Database? _db;

  Future<void> _createV2Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS reading_positions (
        edition_id TEXT NOT NULL,
        surah_number INTEGER NOT NULL,
        verse_number INTEGER NOT NULL,
        branch_id TEXT,
        view_mode TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        PRIMARY KEY (edition_id, surah_number)
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS bookmarks (
        id TEXT PRIMARY KEY,
        edition_id TEXT NOT NULL,
        surah_number INTEGER NOT NULL,
        verse_number INTEGER NOT NULL,
        branch_id TEXT,
        label_ar TEXT,
        color_key TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
  }

  Future<void> _createV3TafsirTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS tafsir_cache (
        source_slug TEXT NOT NULL,
        surah_number INTEGER NOT NULL,
        hafs_ayah INTEGER NOT NULL,
        text_ar TEXT NOT NULL,
        fetched_at TEXT NOT NULL,
        PRIMARY KEY (source_slug, surah_number, hafs_ayah)
      )
    ''');
  }

  Future<void> _createV4Tables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS quiz_results (
        id TEXT PRIMARY KEY,
        mode TEXT NOT NULL,
        edition_id TEXT NOT NULL,
        surah_number INTEGER NOT NULL,
        branch_id TEXT,
        correct_count INTEGER NOT NULL,
        total_questions INTEGER NOT NULL,
        missed_verses TEXT NOT NULL,
        duration_seconds INTEGER NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS favorite_reciters (
        read_id INTEGER PRIMARY KEY
      )
    ''');
  }

  Future<Database> _open() async {
    if (_db != null) return _db!;
    final dbPath = p.join(await getDatabasesPath(), _dbName);
    _db = await openDatabase(
      dbPath,
      version: 4,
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
        await _createV2Tables(db);
        await _createV3TafsirTable(db);
        await _createV4Tables(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createV2Tables(db);
        }
        if (oldVersion < 3) {
          await _createV3TafsirTable(db);
        }
        if (oldVersion < 4) {
          await _createV4Tables(db);
        }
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
  Future<Map<String, ReadingPosition>> loadAllReadingPositions() async {
    final db = await _open();
    final rows = await db.query('reading_positions');
    final out = <String, ReadingPosition>{};
    for (final r in rows) {
      final ed = r['edition_id'] as String;
      final sNo = r['surah_number'] as int;
      final vmName = r['view_mode'] as String;
      out['$ed:$sNo'] = ReadingPosition(
        editionId: ed,
        surahNumber: sNo,
        verseNumber: r['verse_number'] as int,
        branchId: r['branch_id'] as String?,
        viewMode: MapViewMode.values.firstWhere(
          (m) => m.name == vmName,
          orElse: () => MapViewMode.tree,
        ),
        updatedAt: DateTime.parse(r['updated_at'] as String),
      );
    }
    return out;
  }

  @override
  Future<void> saveReadingPosition(ReadingPosition position) async {
    final db = await _open();
    await db.insert(
      'reading_positions',
      {
        'edition_id': position.editionId,
        'surah_number': position.surahNumber,
        'verse_number': position.verseNumber,
        'branch_id': position.branchId,
        'view_mode': position.viewMode.name,
        'updated_at': position.updatedAt.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<BookmarkEntry>> loadAllBookmarks() async {
    final db = await _open();
    final rows = await db.query('bookmarks', orderBy: 'created_at DESC');
    return [
      for (final r in rows)
        BookmarkEntry(
          id: r['id'] as String,
          editionId: r['edition_id'] as String,
          surahNumber: r['surah_number'] as int,
          verseNumber: r['verse_number'] as int,
          branchId: r['branch_id'] as String?,
          labelAr: r['label_ar'] as String?,
          colorKey: ThematicColorKey.values.firstWhere(
            (c) => c.name == (r['color_key'] as String?),
            orElse: () => ThematicColorKey.deepGold,
          ),
          createdAt: DateTime.parse(r['created_at'] as String),
        ),
    ];
  }

  @override
  Future<void> saveBookmark(BookmarkEntry bookmark) async {
    final db = await _open();
    await db.insert(
      'bookmarks',
      {
        'id': bookmark.id,
        'edition_id': bookmark.editionId,
        'surah_number': bookmark.surahNumber,
        'verse_number': bookmark.verseNumber,
        'branch_id': bookmark.branchId,
        'label_ar': bookmark.labelAr,
        'color_key': bookmark.colorKey.name,
        'created_at': bookmark.createdAt.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteBookmark(String id) async {
    final db = await _open();
    await db.delete('bookmarks', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<List<QuizResult>> loadAllQuizResults() async {
    final db = await _open();
    final rows = await db.query('quiz_results', orderBy: 'created_at DESC', limit: 200);
    return [
      for (final r in rows)
        QuizResult(
          id: r['id'] as String,
          mode: QuizMode.values.firstWhere(
            (m) => m.name == r['mode'],
            orElse: () => QuizMode.cloze,
          ),
          editionId: r['edition_id'] as String,
          surahNumber: r['surah_number'] as int,
          branchId: r['branch_id'] as String?,
          correctCount: r['correct_count'] as int,
          totalQuestions: r['total_questions'] as int,
          missedVerses: ((r['missed_verses'] as String?) ?? '')
              .split(',')
              .where((s) => s.isNotEmpty)
              .map(int.parse)
              .toList(),
          durationSeconds: r['duration_seconds'] as int,
          createdAt: DateTime.parse(r['created_at'] as String),
        ),
    ];
  }

  @override
  Future<void> saveQuizResult(QuizResult result) async {
    final db = await _open();
    await db.insert(
      'quiz_results',
      {
        'id': result.id,
        'mode': result.mode.name,
        'edition_id': result.editionId,
        'surah_number': result.surahNumber,
        'branch_id': result.branchId,
        'correct_count': result.correctCount,
        'total_questions': result.totalQuestions,
        'missed_verses': result.missedVerses.join(','),
        'duration_seconds': result.durationSeconds,
        'created_at': result.createdAt.toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<Set<int>> loadFavoriteReciters() async {
    final db = await _open();
    final rows = await db.query('favorite_reciters');
    return {for (final r in rows) r['read_id'] as int};
  }

  @override
  Future<void> setFavoriteReciters(Set<int> readIds) async {
    final db = await _open();
    await db.transaction((tx) async {
      await tx.delete('favorite_reciters');
      for (final id in readIds) {
        await tx.insert('favorite_reciters', {'read_id': id});
      }
    });
  }

  @override
  Future<void> clearAllLearnerData() async {
    final db = await _open();
    await db.transaction((tx) async {
      await tx.delete('branch_progress');
      await tx.delete('fsrs_schedules');
      await tx.delete('recall_history');
      await tx.delete('reading_positions');
      await tx.delete('bookmarks');
      await tx.delete('quiz_results');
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
  final Map<String, ReadingPosition> readingPositions = {};
  final Map<String, BookmarkEntry> bookmarks = {};
  final List<QuizResult> quizResults = [];
  final Set<int> favoriteReciters = {};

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
  Future<Map<String, ReadingPosition>> loadAllReadingPositions() async => Map.of(readingPositions);

  @override
  Future<void> saveReadingPosition(ReadingPosition position) async =>
      readingPositions['${position.editionId}:${position.surahNumber}'] = position;

  @override
  Future<List<BookmarkEntry>> loadAllBookmarks() async {
    final list = bookmarks.values.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  @override
  Future<void> saveBookmark(BookmarkEntry bookmark) async => bookmarks[bookmark.id] = bookmark;

  @override
  Future<void> deleteBookmark(String id) async => bookmarks.remove(id);

  @override
  Future<List<QuizResult>> loadAllQuizResults() async => List.of(quizResults);

  @override
  Future<void> saveQuizResult(QuizResult result) async {
    quizResults.removeWhere((q) => q.id == result.id);
    quizResults.insert(0, result);
  }

  @override
  Future<Set<int>> loadFavoriteReciters() async => Set.of(favoriteReciters);

  @override
  Future<void> setFavoriteReciters(Set<int> readIds) async {
    favoriteReciters
      ..clear()
      ..addAll(readIds);
  }

  @override
  Future<void> clearAllLearnerData() async {
    settings.clear();
    progress.clear();
    schedules.clear();
    history.clear();
    readingPositions.clear();
    bookmarks.clear();
    quizResults.clear();
  }
}

import 'package:daily_vocab/data/database.dart';
import 'package:daily_vocab/services/streak_service.dart';
import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProgressService {
  /// Intervalle (en jours) avant la prochaine révision, indexé par boîte (1 à 5).
  static const List<int> intervalsDays = [0, 1, 3, 7, 14, 30];
  static const int maxBox = 5;

  final AppDatabase _db;
  final StreakService? _streak;

  ProgressService(this._db, {this._streak});

  static DateTime _startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);
  static DateTime _addDays(DateTime day, int days) =>
      DateTime(day.year, day.month, day.day + days);

  /// Ajoute les entrées débloqués (ignorées si déjà présentes). Révision prévue demain.
  Future<void> addUnlocked(List<String> ids, {DateTime? now}) async {
    if (ids.isEmpty) return;
    final moment = now ?? DateTime.now();
    final due = _addDays(_startOfDay(moment), intervalsDays[1]);
    await _db.batch((b) {
      b.insertAll(_db.entryProgress, [
        for (var i = 0; i < ids.length; i++)
          // +i ms pour garder l'ordre de déblocage
          EntryProgressCompanion.insert(
            entryId: ids[i],
            dueDate: due,
            firstSeenAt: moment.add(Duration(microseconds: i)),
          ),
      ], mode: InsertMode.insertOrIgnore);
    });
    await _streak?.markActive(now: moment);
  }

  Future<List<String>> learnedIdsNewestFirst() async {
    final rows = await (_db.select(
      _db.entryProgress,
    )..orderBy([(t) => OrderingTerm.desc(t.firstSeenAt)])).get();
    return rows.map((r) => r.entryId).toList();
  }

  /// Entrées à réviser aujourd'hui (ou en retard), les plus en retard d'abord.
  Future<List<String>> dueIds({DateTime? now}) async {
    final endOfToday = _addDays(_startOfDay(now ?? DateTime.now()), 1);
    final rows =
        await (_db.select(_db.entryProgress)
              ..where((t) => t.dueDate.isSmallerThanValue(endOfToday))
              ..orderBy([
                (t) => OrderingTerm.asc(t.dueDate),
                (t) => OrderingTerm.asc(t.box),
              ]))
            .get();
    return rows.map((r) => r.entryId).toList();
  }

  /// Nombre d'entrées par boîte : {1: 12, 2: 5...}
  Future<Map<int, int>> countByBox() async {
    final count = _db.entryProgress.entryId.count();
    final query = _db.selectOnly(_db.entryProgress)
      ..addColumns([_db.entryProgress.box, count])
      ..groupBy([_db.entryProgress.box]);
    final rows = await query.get();
    return {
      for (final r in rows) r.read(_db.entryProgress.box)!: r.read(count) ?? 0,
    };
  }

  Future<void> recordAnswer({
    required String entryId,
    required bool correct,
    required String exerciseType,
    DateTime? now,
  }) async {
    final moment = now ?? DateTime.now();
    final today = _startOfDay(moment);

    await _db.transaction(() async {
      await _db
          .into(_db.reviewLogs)
          .insert(
            ReviewLogsCompanion.insert(
              entryId: entryId,
              correct: correct,
              exerciseType: exerciseType,
              answeredAt: moment,
            ),
          );

      final current = await (_db.select(
        _db.entryProgress,
      )..where((t) => t.entryId.equals(entryId))).getSingleOrNull();
      if (current == null) {
        await _db
            .into(_db.entryProgress)
            .insert(
              EntryProgressCompanion.insert(
                entryId: entryId,
                dueDate: _addDays(today, intervalsDays[1]),
                firstSeenAt: moment,
                timesCorrect: Value(correct ? 1 : 0),
                timesWrong: Value(correct ? 0 : 1),
                lastReviewedAt: Value(moment),
              ),
            );
        return;
      }

      final isDue = current.dueDate.isBefore(_addDays(today, 1));
      var box = current.box;
      var due = current.dueDate;

      if (!correct) {
        box = 1;
        due = _addDays(today, intervalsDays[1]);
      } else if (isDue) {
        box = box >= maxBox ? maxBox : box + 1;
        due = _addDays(today, intervalsDays[box]);
      }
      // Bonne réponse sur un mot pas encore dû : on enregistre sans le faire monter.

      await (_db.update(
        _db.entryProgress,
      )..where((t) => t.entryId.equals(entryId))).write(
        EntryProgressCompanion(
          box: Value(box),
          dueDate: Value(due),
          timesCorrect: Value(current.timesCorrect + (correct ? 1 : 0)),
          timesWrong: Value(current.timesWrong + (correct ? 0 : 1)),
          lastReviewedAt: Value(moment),
        ),
      );
    });
    await _streak?.markActive(now: moment);
  }

  /// Reprend l'ancienne liste "leaned_ids" de shared_preferences (étape 3), une seule fois.
  Future<void> migrateFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getStringList('learned_ids');
    if (legacy == null) return;
    await addUnlocked(legacy);
    await prefs.remove('learned_ids');
  }

  /// Pour tester : rend toutes les entrées "à réviser aujourd'hui".
  Future<void> debugMakeAllDue() async {
    await _db
        .update(_db.entryProgress)
        .write(
          EntryProgressCompanion(dueDate: Value(_startOfDay(DateTime.now()))),
        );
  }
}

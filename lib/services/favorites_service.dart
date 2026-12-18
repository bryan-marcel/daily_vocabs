import 'package:daily_vocab/data/database.dart';
import 'package:drift/drift.dart';

class FavoritesService {
  final AppDatabase _db;

  FavoritesService(this._db);

  /// Emits the set of favorite ids now and after every change.
  Stream<Set<String>> watchIds() {
    return _db
        .select(_db.favorites)
        .watch()
        .map((rows) => rows.map((r) => r.entryId).toSet());
  }

  Future<List<String>> idsNewestFirst() async {
    final rows = await (_db.select(
      _db.favorites,
    )..orderBy([(t) => OrderingTerm.desc(t.addedAt)])).get();
    return rows.map((r) => r.entryId).toList();
  }

  Future<bool> isFavorite(String entryId) async {
    final row = await (_db.select(
      _db.favorites,
    )..where((t) => t.entryId.equals(entryId))).getSingleOrNull();
    return row != null;
  }

  /// Returns true if the entry is now a favorite
  Future<bool> toggle(String entryId) async {
    if (await isFavorite(entryId)) {
      await (_db.delete(
        _db.favorites,
      )..where((t) => t.entryId.equals(entryId))).go();
      return false;
    }
    await _db
        .into(_db.favorites)
        .insert(
          FavoritesCompanion.insert(entryId: entryId),
          mode: InsertMode.insertOrIgnore,
        );
    return true;
  }
}

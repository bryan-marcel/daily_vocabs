import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

/// Progression Leitner de chaque mot/idiom débloqué.
@DataClassName('ProgressEntry')
class EntryProgress extends Table {
  TextColumn get entryId => text()();
  IntColumn get box => integer().withDefault(const Constant(1))();
  DateTimeColumn get dueDate => dateTime()();
  IntColumn get timesCorrect => integer().withDefault(const Constant(0))();
  IntColumn get timesWrong => integer().withDefault(const Constant(0))();
  DateTimeColumn get firstSeenAt => dateTime()();
  DateTimeColumn get lastReviewedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {entryId};
}

/// Historique de toutes les réponses (pour les stats futures).
@DataClassName('ReviewLog')
class ReviewLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entryId => text()();
  BoolColumn get correct => boolean()();
  TextColumn get exerciseType => text()();
  DateTimeColumn get answeredAt => dateTime()();
}

@DriftDatabase(tables: [EntryProgress, ReviewLogs])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(
        executor ??
            driftDatabase(
              name: 'daily_vocab',
              native: const DriftNativeOptions(shareAcrossIsolates: true),
            ),
      );

  @override
  // ignore: override_on_non_overriding_member
  int get schemaVersion => 1;
}

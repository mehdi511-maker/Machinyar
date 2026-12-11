import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

part 'app_database.g.dart';

class Vehicles extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  TextColumn get name => text()();
  TextColumn get brand => text().nullable()();
  TextColumn get model => text().nullable()();
  TextColumn get trim => text().nullable()();
  IntColumn get year => integer().nullable()();
  TextColumn get color => text().nullable()();
  TextColumn get plate => text().nullable()();
  TextColumn get vin => text().nullable()();
  TextColumn get engineNumber => text().nullable()();
  IntColumn get odometerKm => integer().withDefault(const Constant(0))();
  DateTimeColumn get purchaseDate => dateTime().nullable()();
  IntColumn get purchasePriceToman => integer().nullable()();
  TextColumn get notes => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt =>
      dateTime().clientDefault(() => DateTime.now())();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class MaintenanceRecords extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  TextColumn get vehicleId =>
      text().references(Vehicles, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  DateTimeColumn get performedAt => dateTime()();
  IntColumn get odometerKm => integer().nullable()();
  IntColumn get nextOdometerKm => integer().nullable()();
  DateTimeColumn get nextDueAt => dateTime().nullable()();
  TextColumn get workshop => text().nullable()();
  TextColumn get parts => text().nullable()();
  TextColumn get notes => text().nullable()();
  IntColumn get costToman => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Expenses extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  TextColumn get vehicleId =>
      text().references(Vehicles, #id, onDelete: KeyAction.cascade)();
  TextColumn get category => text()();
  IntColumn get amountToman => integer()();
  DateTimeColumn get spentAt => dateTime()();
  IntColumn get odometerKm => integer().nullable()();
  TextColumn get description => text().nullable()();
  TextColumn get maintenanceRecordId =>
      text().nullable().references(MaintenanceRecords, #id,
          onDelete: KeyAction.setNull)();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class OdometerLogs extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  TextColumn get vehicleId =>
      text().references(Vehicles, #id, onDelete: KeyAction.cascade)();
  IntColumn get odometerKm => integer()();
  DateTimeColumn get recordedAt => dateTime()();
  TextColumn get note => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class Reminders extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  TextColumn get vehicleId =>
      text().references(Vehicles, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  DateTimeColumn get dueAt => dateTime().nullable()();
  IntColumn get dueOdometerKm => integer().nullable()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class VehicleDocuments extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  TextColumn get vehicleId =>
      text().references(Vehicles, #id, onDelete: KeyAction.cascade)();
  TextColumn get kind => text()();
  DateTimeColumn get issuedAt => dateTime().nullable()();
  DateTimeColumn get expiresAt => dateTime().nullable()();
  TextColumn get privateFilePath => text().nullable()();
  TextColumn get notes => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(
  tables: [
    Vehicles,
    MaintenanceRecords,
    Expenses,
    OdometerLogs,
    Reminders,
    VehicleDocuments,
    AppSettings,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
      : super(executor ?? driftDatabase(name: 'machinyar'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator migrator) async {
          await migrator.createAll();
        },
        beforeOpen: (OpeningDetails details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );
}

final appDatabaseProvider = Provider<AppDatabase>(
  (Ref ref) => throw StateError('AppDatabase must be provided at startup'),
);

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'app_database.dart';

class VehicleLimitExceeded implements Exception {
  const VehicleLimitExceeded();

  @override
  String toString() => 'نسخه رایگان حداکثر دو خودرو را پشتیبانی می‌کند.';
}

class VehicleRepository {
  VehicleRepository(this._db);

  final AppDatabase _db;

  Stream<List<Vehicle>> watchVehicles() =>
      (_db.select(_db.vehicles)..orderBy([(t) => OrderingTerm.asc(t.name)]))
          .watch();

  Stream<Vehicle?> watchVehicle(String id) =>
      (_db.select(_db.vehicles)..where((t) => t.id.equals(id)))
          .watchSingleOrNull();

  Future<void> saveVehicle(VehiclesCompanion vehicle, {String? id}) async {
    if (vehicle.name.present && vehicle.name.value.trim().isEmpty) {
      throw ArgumentError.value(vehicle.name.value, 'name', 'Must not be empty');
    }
    if (vehicle.odometerKm.present && vehicle.odometerKm.value < 0) {
      throw ArgumentError.value(
          vehicle.odometerKm.value, 'odometerKm', 'Must be non-negative');
    }
    await _db.transaction(() async {
      if (id == null) {
        final count = await _db.customSelect(
          'SELECT COUNT(*) AS count FROM vehicles',
          readsFrom: {_db.vehicles},
        ).getSingle();
        if (count.read<int>('count') >= 2) {
          throw const VehicleLimitExceeded();
        }
      }
      final savedId = id ?? const Uuid().v4();
      if (id == null) {
        await _db.into(_db.vehicles).insert(
              vehicle.copyWith(id: Value(savedId)),
            );
      } else {
        await (_db.update(_db.vehicles)..where((t) => t.id.equals(id)))
            .write(vehicle);
      }

      if (vehicle.isActive.present && vehicle.isActive.value == true) {
        await (_db.update(_db.vehicles)..where((t) => t.id.isNotValue(savedId)))
            .write(const VehiclesCompanion(isActive: Value(false)));
      }
    });
  }

  Future<void> deleteVehicle(String id) async {
    await (_db.delete(_db.vehicles)..where((t) => t.id.equals(id))).go();
  }

  Stream<List<MaintenanceRecord>> watchMaintenance() =>
      (_db.select(_db.maintenanceRecords)
            ..orderBy([(t) => OrderingTerm.desc(t.performedAt)]))
          .watch();

  Future<void> addMaintenance({
    required String vehicleId,
    required String title,
    required DateTime performedAt,
    required int? odometerKm,
    required int? nextOdometerKm,
    required DateTime? nextDueAt,
    required String? workshop,
    required String? parts,
    required String? notes,
    required int costToman,
  }) async {
    if (costToman < 0 ||
        (odometerKm != null && odometerKm < 0) ||
        (nextOdometerKm != null && nextOdometerKm < 0)) {
      throw ArgumentError('Maintenance amounts and odometers must be non-negative');
    }
    await _db.transaction(() async {
      final recordId = const Uuid().v4();
      await _db.into(_db.maintenanceRecords).insert(
            MaintenanceRecordsCompanion.insert(
              id: Value(recordId),
              vehicleId: vehicleId,
              title: title,
              performedAt: performedAt,
              odometerKm: Value(odometerKm),
              nextOdometerKm: Value(nextOdometerKm),
              nextDueAt: Value(nextDueAt),
              workshop: Value(workshop),
              parts: Value(parts),
              notes: Value(notes),
              costToman: Value(costToman),
            ),
          );
      if (costToman > 0) {
        await _db.into(_db.expenses).insert(
              ExpensesCompanion.insert(
                vehicleId: vehicleId,
                category: 'سرویس',
                amountToman: costToman,
                spentAt: performedAt,
                odometerKm: Value(odometerKm),
                description: Value(title),
                maintenanceRecordId: Value(recordId),
              ),
            );
      }
    });
  }

  Stream<List<Expense>> watchExpenses() =>
      (_db.select(_db.expenses)..orderBy([(t) => OrderingTerm.desc(t.spentAt)]))
          .watch();

  Future<void> addExpense({
    required String vehicleId,
    required String category,
    required int amountToman,
    required DateTime spentAt,
    required int? odometerKm,
    required String? description,
  }) async {
    if (amountToman <= 0 || (odometerKm != null && odometerKm < 0)) {
      throw ArgumentError('Expense amount must be positive and odometer non-negative');
    }
    await _db.into(_db.expenses).insert(
          ExpensesCompanion.insert(
            vehicleId: vehicleId,
            category: category,
            amountToman: amountToman,
            spentAt: spentAt,
            odometerKm: Value(odometerKm),
            description: Value(description),
          ),
        );
  }

  Stream<int> watchTotalExpenses() async* {
    final total = _db.expenses.amountToman.sum();
    final query = _db.selectOnly(_db.expenses)..addColumns([total]);
    await for (final rows in query.watch()) {
      yield rows.isEmpty ? 0 : rows.single.read(total) ?? 0;
    }
  }
}

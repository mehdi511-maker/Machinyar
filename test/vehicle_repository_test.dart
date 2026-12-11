import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:machinyar/data/app_database.dart';
import 'package:machinyar/data/vehicle_repository.dart';

void main() {
  late AppDatabase database;
  late VehicleRepository repository;

  setUp(() {
    database = AppDatabase(NativeDatabase.memory());
    repository = VehicleRepository(database);
  });

  tearDown(() async {
    await database.close();
  });

  test('maintenance cost creates one linked expense, not duplicate totals',
      () async {
    await repository.saveVehicle(
      VehiclesCompanion.insert(name: 'خودروی آزمون'),
    );
    final vehicle = await database.select(database.vehicles).getSingle();

    await repository.addMaintenance(
      vehicleId: vehicle.id,
      title: 'تعویض روغن',
      performedAt: DateTime(2026, 12, 1),
      odometerKm: 42000,
      nextOdometerKm: 47000,
      nextDueAt: null,
      workshop: null,
      parts: null,
      notes: null,
      costToman: 850000,
    );

    final expenses = await database.select(database.expenses).get();
    final services = await database.select(database.maintenanceRecords).get();
    expect(services, hasLength(1));
    expect(expenses, hasLength(1));
    expect(expenses.single.maintenanceRecordId, services.single.id);
    expect(expenses.single.amountToman, 850000);
    expect(await repository.watchTotalExpenses().first, 850000);
  });

  test('rejected negative expense is prevented by form validation', () async {
    await repository.saveVehicle(
      VehiclesCompanion.insert(name: 'خودروی آزمون'),
    );
    final vehicle = await database.select(database.vehicles).getSingle();

    await expectLater(
      repository.addExpense(
        vehicleId: vehicle.id,
        category: 'سایر',
        amountToman: -1,
        spentAt: DateTime(2026, 12, 1),
        odometerKm: null,
        description: null,
      ),
      throwsA(isA<ArgumentError>()),
    );
  });

  test('free tier refuses a third vehicle', () async {
    await repository.saveVehicle(VehiclesCompanion.insert(name: 'خودروی یک'));
    await repository.saveVehicle(VehiclesCompanion.insert(name: 'خودروی دو'));

    await expectLater(
      repository.saveVehicle(VehiclesCompanion.insert(name: 'خودروی سه')),
      throwsA(isA<VehicleLimitExceeded>()),
    );
  });
}

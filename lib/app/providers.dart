import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/app_database.dart';
import '../data/vehicle_repository.dart';

final vehicleRepositoryProvider = Provider<VehicleRepository>(
  (Ref ref) => VehicleRepository(ref.watch(appDatabaseProvider)),
);

final vehiclesProvider = StreamProvider((Ref ref) {
  return ref.watch(vehicleRepositoryProvider).watchVehicles();
});

final maintenanceProvider = StreamProvider((Ref ref) {
  return ref.watch(vehicleRepositoryProvider).watchMaintenance();
});

final expensesProvider = StreamProvider((Ref ref) {
  return ref.watch(vehicleRepositoryProvider).watchExpenses();
});

final totalExpensesProvider = StreamProvider((Ref ref) {
  return ref.watch(vehicleRepositoryProvider).watchTotalExpenses();
});

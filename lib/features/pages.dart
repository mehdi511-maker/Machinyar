import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart' hide Column;
import 'package:shamsi_date/shamsi_date.dart';

import '../app/machinyar_app.dart';
import '../app/providers.dart';
import '../data/app_database.dart';
import '../data/vehicle_repository.dart';

String _digits(String value) => value.replaceAllMapped(
      RegExp('[0-9]'),
      (match) => String.fromCharCode(match.group(0)!.codeUnitAt(0) + 1728),
    );

String _date(DateTime value) {
  final jalali = Jalali.fromDateTime(value);
  return _digits('${jalali.year}/${jalali.month}/${jalali.day}');
}
String _toman(int value) => '${_digits(value.toString())} تومان';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicles = ref.watch(vehiclesProvider);
    final total = ref.watch(totalExpensesProvider);
    return _PageScaffold(
      title: 'ماشین‌یار',
      actions: [
        IconButton(
          tooltip: 'تغییر پوسته',
          onPressed: () => ref.read(themeModeProvider.notifier).state =
              !ref.read(themeModeProvider),
          icon: Icon(ref.watch(themeModeProvider)
              ? Icons.light_mode_outlined
              : Icons.dark_mode_outlined),
        ),
      ],
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('همراه مطمئن خودروی شما',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          _DataCard(
            icon: Icons.directions_car,
            title: 'خودروهای من',
            value: vehicles.when(
              data: (items) => _digits('${items.length} خودرو'),
              error: (_, __) => 'خطا در خواندن اطلاعات',
              loading: () => '...',
            ),
          ),
          const SizedBox(height: 12),
          _DataCard(
            icon: Icons.payments_outlined,
            title: 'مجموع هزینه‌های ثبت‌شده',
            value: total.when(
              data: _toman,
              error: (_, __) => 'خطا در خواندن اطلاعات',
              loading: () => '...',
            ),
          ),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'اطلاعات شما روی همین دستگاه ذخیره می‌شود. در حال حاضر بانک اطلاعاتی فنی خودروها خالی است؛ بنابراین مشخصات فنی تأییدنشده نمایش داده نمی‌شود.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class VehiclesPage extends ConsumerWidget {
  const VehiclesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(vehiclesProvider);
    return _PageScaffold(
      title: 'خودروها',
      actions: [
        IconButton(
          tooltip: 'افزودن خودرو',
          onPressed: () => _editVehicle(context, ref),
          icon: const Icon(Icons.add),
        ),
      ],
      child: result.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorView(message: 'خواندن خودروها ناموفق بود: $error'),
        data: (vehicles) => vehicles.isEmpty
            ? _EmptyView(
                icon: Icons.directions_car_outlined,
                message: 'هنوز خودرویی ثبت نشده است.',
                action: FilledButton.icon(
                  onPressed: () => _editVehicle(context, ref),
                  icon: const Icon(Icons.add),
                  label: const Text('افزودن خودرو'),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: vehicles.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final vehicle = vehicles[index];
                  return Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                          child: Icon(Icons.directions_car_outlined)),
                      title: Text(vehicle.name),
                      subtitle: Text(
                        '${[vehicle.brand, vehicle.model, vehicle.year?.toString()].whereType<String>().where((s) => s.isNotEmpty).join(' ')}\n'
                        'کارکرد: ${_digits(vehicle.odometerKm.toString())} کیلومتر'
                        '${vehicle.isActive ? '  •  خودروی فعال' : ''}',
                      ),
                      isThreeLine: true,
                      onTap: () => _editVehicle(context, ref, vehicle: vehicle),
                      trailing: PopupMenuButton<String>(
                        onSelected: (action) async {
                          if (action == 'active') {
                            await ref.read(vehicleRepositoryProvider).saveVehicle(
                                  VehiclesCompanion(
                                    isActive: const Value(true),
                                  ),
                                  id: vehicle.id,
                                );
                          } else if (action == 'delete' &&
                              await _confirmDelete(context, vehicle.name)) {
                            await ref
                                .read(vehicleRepositoryProvider)
                                .deleteVehicle(vehicle.id);
                          } else if (action == 'edit' && context.mounted) {
                            await _editVehicle(context, ref, vehicle: vehicle);
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'active', child: Text('انتخاب خودروی فعال')),
                          PopupMenuItem(value: 'edit', child: Text('ویرایش')),
                          PopupMenuItem(value: 'delete', child: Text('حذف خودرو')),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class ServicesPage extends ConsumerWidget {
  const ServicesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(maintenanceProvider);
    final vehicles = ref.watch(vehiclesProvider).valueOrNull ?? const <Vehicle>[];
    return _PageScaffold(
      title: 'سرویس‌ها',
      actions: [
        IconButton(
          tooltip: 'ثبت سرویس',
          onPressed: vehicles.isEmpty
              ? () => _showMessage(context, 'ابتدا یک خودرو ثبت کنید.')
              : () => _addMaintenance(context, ref, vehicles),
          icon: const Icon(Icons.add),
        ),
      ],
      child: records.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorView(message: 'خواندن سوابق ناموفق بود: $error'),
        data: (items) => items.isEmpty
            ? _EmptyView(
                icon: Icons.build_outlined,
                message: 'سابقه سرویسی ثبت نشده است.',
                action: vehicles.isEmpty
                    ? null
                    : FilledButton.icon(
                        onPressed: () => _addMaintenance(context, ref, vehicles),
                        icon: const Icon(Icons.add),
                        label: const Text('ثبت سرویس'),
                      ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final vehicleName = _vehicleName(vehicles, item.vehicleId);
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.build_circle_outlined),
                      title: Text(item.title),
                      subtitle: Text(
                        '${vehicleName ?? 'خودرو'} • ${_date(item.performedAt)}'
                        '${item.odometerKm == null ? '' : ' • ${_digits(item.odometerKm.toString())} کیلومتر'}'
                        '${item.costToman > 0 ? '\nهزینه: ${_toman(item.costToman)}' : ''}',
                      ),
                      isThreeLine: item.costToman > 0,
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class ExpensesPage extends ConsumerWidget {
  const ExpensesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(expensesProvider);
    final vehicles = ref.watch(vehiclesProvider).valueOrNull ?? const <Vehicle>[];
    return _PageScaffold(
      title: 'هزینه‌ها',
      actions: [
        IconButton(
          tooltip: 'ثبت هزینه',
          onPressed: vehicles.isEmpty
              ? () => _showMessage(context, 'ابتدا یک خودرو ثبت کنید.')
              : () => _addExpense(context, ref, vehicles),
          icon: const Icon(Icons.add),
        ),
      ],
      child: records.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorView(message: 'خواندن هزینه‌ها ناموفق بود: $error'),
        data: (items) => items.isEmpty
            ? _EmptyView(
                icon: Icons.payments_outlined,
                message: 'هزینه‌ای ثبت نشده است.',
                action: vehicles.isEmpty
                    ? null
                    : FilledButton.icon(
                        onPressed: () => _addExpense(context, ref, vehicles),
                        icon: const Icon(Icons.add),
                        label: const Text('ثبت هزینه'),
                      ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final item = items[index];
                  final vehicleName = _vehicleName(vehicles, item.vehicleId);
                  return Card(
                    child: ListTile(
                      leading: const Icon(Icons.receipt_long_outlined),
                      title: Text(item.category),
                      subtitle: Text(
                        '${vehicleName ?? 'خودرو'} • ${_date(item.spentAt)}'
                        '${item.description == null ? '' : '\n${item.description}'}',
                      ),
                      isThreeLine: item.description != null,
                      trailing: Text(_toman(item.amountToman)),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class ReportsPage extends ConsumerWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(totalExpensesProvider);
    final expenses = ref.watch(expensesProvider).valueOrNull ?? const <Expense>[];
    final byCategory = <String, int>{};
    for (final item in expenses) {
      byCategory.update(item.category, (value) => value + item.amountToman,
          ifAbsent: () => item.amountToman);
    }
    return _PageScaffold(
      title: 'گزارش‌ها',
      child: total.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _ErrorView(message: 'ساخت گزارش ناموفق بود: $error'),
        data: (amount) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _DataCard(
              icon: Icons.account_balance_wallet_outlined,
              title: 'مجموع تمام هزینه‌های ثبت‌شده',
              value: _toman(amount),
            ),
            const SizedBox(height: 16),
            Text('هزینه به تفکیک دسته', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (byCategory.isEmpty)
              const Card(child: ListTile(title: Text('برای این گزارش داده‌ای وجود ندارد.')))
            else
              ...byCategory.entries.map((entry) => Card(
                    child: ListTile(
                      title: Text(entry.key),
                      trailing: Text(_toman(entry.value)),
                    ),
                  )),
            const SizedBox(height: 14),
            const Text(
              'این گزارش فعلاً بر اساس هزینه‌های ثبت‌شده روی همین دستگاه است. خروجی فایل و فیلتر بازه زمانی در نسخه فعلی ارائه نشده است.',
            ),
          ],
        ),
      ),
    );
  }
}

class _PageScaffold extends StatelessWidget {
  const _PageScaffold({
    required this.title,
    required this.child,
    this.actions = const [],
  });

  final String title;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title), actions: actions),
        body: child,
      );
}

class _DataCard extends StatelessWidget {
  const _DataCard(
      {required this.icon, required this.title, required this.value});

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Icon(icon, size: 30, color: Theme.of(context).colorScheme.secondary),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.bodyMedium),
                    const SizedBox(height: 6),
                    Text(value, style: Theme.of(context).textTheme.titleMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _EmptyView extends StatelessWidget {
  const _EmptyView({required this.icon, required this.message, this.action});
  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: Theme.of(context).colorScheme.secondary),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              if (action != null) ...[
                const SizedBox(height: 16),
                action!,
              ],
            ],
          ),
        ),
      );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) =>
      Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(message)));
}

Future<void> _editVehicle(BuildContext context, WidgetRef ref,
    {Vehicle? vehicle}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _VehicleForm(
      vehicle: vehicle,
      onSave: (companion) => ref
          .read(vehicleRepositoryProvider)
          .saveVehicle(companion, id: vehicle?.id),
    ),
  );
}

Future<void> _addMaintenance(
    BuildContext context, WidgetRef ref, List<Vehicle> vehicles) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _MaintenanceForm(
      vehicles: vehicles,
      onSave: ({
        required vehicleId,
        required title,
        required performedAt,
        required odometerKm,
        required nextOdometerKm,
        required nextDueAt,
        required workshop,
        required parts,
        required notes,
        required costToman,
      }) =>
          ref.read(vehicleRepositoryProvider).addMaintenance(
            vehicleId: vehicleId,
            title: title,
            performedAt: performedAt,
            odometerKm: odometerKm,
            nextOdometerKm: nextOdometerKm,
            nextDueAt: nextDueAt,
            workshop: workshop,
            parts: parts,
            notes: notes,
            costToman: costToman,
          ),
    ),
  );
}

Future<void> _addExpense(
    BuildContext context, WidgetRef ref, List<Vehicle> vehicles) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _ExpenseForm(
      vehicles: vehicles,
      onSave: ({
        required vehicleId,
        required category,
        required amountToman,
        required spentAt,
        required odometerKm,
        required description,
      }) =>
          ref.read(vehicleRepositoryProvider).addExpense(
            vehicleId: vehicleId,
            category: category,
            amountToman: amountToman,
            spentAt: spentAt,
            odometerKm: odometerKm,
            description: description,
          ),
    ),
  );
}

Future<bool> _confirmDelete(BuildContext context, String name) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف خودرو'),
        content: Text('خودرو «$name» و سوابق وابسته به آن حذف می‌شوند. ادامه می‌دهید؟'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('انصراف')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('حذف')),
        ],
      ),
    ) ??
    false;

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

String? _vehicleName(List<Vehicle> vehicles, String id) {
  for (final vehicle in vehicles) {
    if (vehicle.id == id) return vehicle.name;
  }
  return null;
}

class _VehicleForm extends StatefulWidget {
  const _VehicleForm({required this.onSave, this.vehicle});
  final Vehicle? vehicle;
  final Future<void> Function(VehiclesCompanion) onSave;

  @override
  State<_VehicleForm> createState() => _VehicleFormState();
}

class _VehicleFormState extends State<_VehicleForm> {
  late final _name = TextEditingController(text: widget.vehicle?.name ?? '');
  late final _brand = TextEditingController(text: widget.vehicle?.brand ?? '');
  late final _model = TextEditingController(text: widget.vehicle?.model ?? '');
  late final _year = TextEditingController(text: widget.vehicle?.year?.toString() ?? '');
  late final _odometer = TextEditingController(text: '${widget.vehicle?.odometerKm ?? 0}');
  late final _plate = TextEditingController(text: widget.vehicle?.plate ?? '');
  late bool _active = widget.vehicle?.isActive ?? true;
  bool _saving = false;

  @override
  void dispose() {
    for (final controller in [_name, _brand, _model, _year, _odometer, _plate]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final odometer = int.tryParse(_odometer.text.trim());
    final year = _year.text.trim().isEmpty ? null : int.tryParse(_year.text.trim());
    if (name.isEmpty || odometer == null || odometer < 0 ||
        (_year.text.trim().isNotEmpty && (year == null || year < 1300 || year > 1500))) {
      _showMessage(context, 'نام، کارکرد و سال ساخت را بررسی کنید.');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(VehiclesCompanion(
        name: Value(name),
        brand: Value(_nullable(_brand.text)),
        model: Value(_nullable(_model.text)),
        year: Value(year),
        odometerKm: Value(odometer),
        plate: Value(_nullable(_plate.text)),
        isActive: Value(_active),
      ));
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) _showMessage(context, 'ذخیره خودرو انجام نشد: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.vehicle == null ? 'افزودن خودرو' : 'ویرایش خودرو',
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 14),
              _field(_name, 'نام خودرو *'),
              _field(_brand, 'برند'),
              _field(_model, 'مدل'),
              _field(_year, 'سال ساخت', number: true),
              _field(_odometer, 'کارکرد فعلی (کیلومتر) *', number: true),
              _field(_plate, 'شماره پلاک'),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _active,
                onChanged: (value) => setState(() => _active = value),
                title: const Text('خودروی فعال'),
              ),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(_saving ? 'در حال ذخیره...' : 'ذخیره'),
                ),
              ),
            ],
          ),
        ),
      );
}

class _MaintenanceForm extends StatefulWidget {
  const _MaintenanceForm({required this.vehicles, required this.onSave});
  final List<Vehicle> vehicles;
  final Future<void> Function({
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
  }) onSave;

  @override
  State<_MaintenanceForm> createState() => _MaintenanceFormState();
}

class _MaintenanceFormState extends State<_MaintenanceForm> {
  late String _vehicleId = widget.vehicles.first.id;
  final _title = TextEditingController();
  final _cost = TextEditingController(text: '0');
  final _odometer = TextEditingController();
  final _nextKm = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _cost.dispose();
    _odometer.dispose();
    _nextKm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    final cost = int.tryParse(_cost.text.trim());
    final km = _optionalInt(_odometer.text);
    final nextKm = _optionalInt(_nextKm.text);
    if (title.isEmpty || cost == null || cost < 0 || !_validOptionalKm(km) ||
        !_validOptionalKm(nextKm)) {
      _showMessage(context, 'عنوان، هزینه و کیلومترها را بررسی کنید.');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(
        vehicleId: _vehicleId,
        title: title,
        performedAt: _date,
        odometerKm: km,
        nextOdometerKm: nextKm,
        nextDueAt: null,
        workshop: null,
        parts: null,
        notes: null,
        costToman: cost,
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) _showMessage(context, 'ثبت سرویس ناموفق بود: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => _formSheet(
        context,
        title: 'ثبت سرویس',
        children: [
          _vehicleDropdown(widget.vehicles, _vehicleId,
              (value) => setState(() => _vehicleId = value!)),
          _field(_title, 'عنوان سرویس *'),
          _dateButton(context, _date, (date) => setState(() => _date = date)),
          _field(_odometer, 'کیلومتر هنگام سرویس', number: true),
          _field(_nextKm, 'کیلومتر سرویس بعدی', number: true),
          _field(_cost, 'هزینه (تومان)', number: true),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'در حال ذخیره...' : 'ثبت سرویس'),
          ),
        ],
      );
}

class _ExpenseForm extends StatefulWidget {
  const _ExpenseForm({required this.vehicles, required this.onSave});
  final List<Vehicle> vehicles;
  final Future<void> Function({
    required String vehicleId,
    required String category,
    required int amountToman,
    required DateTime spentAt,
    required int? odometerKm,
    required String? description,
  }) onSave;

  @override
  State<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends State<_ExpenseForm> {
  static const _categories = [
    'سوخت',
    'روغن و فیلتر',
    'سرویس دوره‌ای',
    'تعمیرات',
    'لاستیک',
    'بیمه',
    'عوارض',
    'معاینه فنی',
    'شست‌وشو',
    'پارکینگ',
    'جریمه',
    'لوازم جانبی',
    'سایر',
  ];
  late String _vehicleId = widget.vehicles.first.id;
  String _category = _categories.first;
  final _amount = TextEditingController();
  final _odometer = TextEditingController();
  final _description = TextEditingController();
  DateTime _date = DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _amount.dispose();
    _odometer.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = int.tryParse(_amount.text.trim());
    final km = _optionalInt(_odometer.text);
    if (amount == null || amount <= 0 || !_validOptionalKm(km)) {
      _showMessage(context, 'مبلغ و کیلومتر را بررسی کنید.');
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave(
        vehicleId: _vehicleId,
        category: _category,
        amountToman: amount,
        spentAt: _date,
        odometerKm: km,
        description: _nullable(_description.text),
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (mounted) _showMessage(context, 'ثبت هزینه ناموفق بود: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => _formSheet(
        context,
        title: 'ثبت هزینه',
        children: [
          _vehicleDropdown(widget.vehicles, _vehicleId,
              (value) => setState(() => _vehicleId = value!)),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'دسته‌بندی'),
            items: _categories
                .map((value) => DropdownMenuItem(value: value, child: Text(value)))
                .toList(),
            onChanged: (value) => setState(() => _category = value!),
          ),
          _field(_amount, 'مبلغ (تومان) *', number: true),
          _dateButton(context, _date, (date) => setState(() => _date = date)),
          _field(_odometer, 'کیلومتر خودرو', number: true),
          _field(_description, 'توضیحات'),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(_saving ? 'در حال ذخیره...' : 'ثبت هزینه'),
          ),
        ],
      );
}

Widget _formSheet(BuildContext context,
        {required String title, required List<Widget> children}) =>
    Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            ...children.expand((child) => [child, const SizedBox(height: 10)]),
          ],
        ),
      ),
    );

Widget _field(TextEditingController controller, String label,
        {bool number = false}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: controller,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(labelText: label),
      ),
    );

Widget _vehicleDropdown(List<Vehicle> vehicles, String value,
        ValueChanged<String?> onChanged) =>
    DropdownButtonFormField<String>(
      initialValue: value,
      decoration: const InputDecoration(labelText: 'خودرو'),
      items: vehicles
          .map((vehicle) =>
              DropdownMenuItem(value: vehicle.id, child: Text(vehicle.name)))
          .toList(),
      onChanged: onChanged,
    );

Widget _dateButton(
        BuildContext context, DateTime date, ValueChanged<DateTime> onChanged) =>
    OutlinedButton.icon(
      onPressed: () async {
        final selected = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(1950),
          lastDate: DateTime(2100),
          locale: const Locale('fa', 'IR'),
        );
        if (selected != null) onChanged(selected);
      },
      icon: const Icon(Icons.calendar_month_outlined),
      label: Text('تاریخ: ${_date(date)}'),
    );

int? _optionalInt(String value) =>
    value.trim().isEmpty ? null : int.tryParse(value.trim());
bool _validOptionalKm(int? value) => value == null || value >= 0;
String? _nullable(String value) =>
    value.trim().isEmpty ? null : value.trim();

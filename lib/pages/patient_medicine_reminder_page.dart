import 'package:flutter/material.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';

class PatientMedicineReminderPage extends StatefulWidget {
  const PatientMedicineReminderPage({super.key});

  @override
  State<PatientMedicineReminderPage> createState() =>
      _PatientMedicineReminderPageState();
}

class _PatientMedicineReminderPageState
    extends State<PatientMedicineReminderPage> {
  String filter = 'active';
  bool loading = true;
  List<Map<String, dynamic>> medicines = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final patientId = AppSession.roleEntityId;
    if (patientId == null) return;
    try {
      final list = await ApiService.listReminders(patientId);
      if (!mounted) return;
      setState(() {
        medicines = list
            .map(
              (r) => {
                'id': r['id'],
                'name': r['medicine_name'],
                'time': r['reminder_time'],
                'consumed': r['consumed'] ?? false,
                'streak': r['streak'] ?? 0,
              },
            )
            .toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> markConsumed(int index, bool consumed) async {
    final patientId = AppSession.roleEntityId;
    if (patientId == null) return;
    final reminderId = medicines[index]['id'] as String?;
    if (reminderId == null) return;
    await ApiService.setReminderConsumed(
      patientId: patientId,
      reminderId: reminderId,
      consumed: consumed,
    );
    await _load();
  }

  void addReminder() {
    final nameController = TextEditingController();
    final timeController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Reminder'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Medicine Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: timeController,
              decoration: const InputDecoration(labelText: 'Time (e.g. 8:00 AM)'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameController.text.trim().isEmpty || timeController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter medicine and time')),
                );
                return;
              }
              final patientId = AppSession.roleEntityId;
              if (patientId == null) return;
              try {
                await ApiService.addReminder(
                  patientId: patientId,
                  medicineName: nameController.text.trim(),
                  reminderTime: timeController.text.trim(),
                );
                if (!context.mounted) return;
                Navigator.pop(context);
                await _load();
              } catch (e) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                );
              }
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const SafeArea(child: Center(child: CircularProgressIndicator()));
    }
    final filtered = medicines.where((m) {
      if (filter == 'all') return true;
      if (filter == 'consumed') return m['consumed'] == true;
      return m['consumed'] != true;
    }).toList();
    final consumedCount = medicines.where((m) => m['consumed'] == true).length;

    return SafeArea(
      child: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total ${medicines.length}'),
                      Text('Done $consumedCount'),
                      Text('Pending ${medicines.length - consumedCount}'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Active'),
                    selected: filter == 'active',
                    onSelected: (_) => setState(() => filter = 'active'),
                  ),
                  ChoiceChip(
                    label: const Text('Consumed'),
                    selected: filter == 'consumed',
                    onSelected: (_) => setState(() => filter = 'consumed'),
                  ),
                  ChoiceChip(
                    label: const Text('All'),
                    selected: filter == 'all',
                    onSelected: (_) => setState(() => filter = 'all'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (filtered.isEmpty)
                const Card(
                  child: ListTile(
                    title: Text('No reminders'),
                    subtitle: Text('Tap + to add a medicine reminder.'),
                  ),
                )
              else
                ...filtered.map((med) {
                  final index = medicines.indexOf(med);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Icon(
                        Icons.medication,
                        color: med['consumed'] ? Colors.green : Colors.red,
                      ),
                      title: Text(med['name']),
                      subtitle: Text('Time: ${med['time']}\nStreak: ${med['streak']} days'),
                      trailing: med['consumed']
                          ? TextButton(
                              onPressed: () {
                                markConsumed(index, false);
                              },
                              child: const Text('Undo'),
                            )
                          : ElevatedButton(
                              onPressed: () => markConsumed(index, true),
                              child: const Text('Mark'),
                            ),
                    ),
                  );
                }),
            ],
          ),
          Positioned(
            right: 24,
            bottom: 24,
            child: FloatingActionButton(
              onPressed: addReminder,
              child: const Icon(Icons.add),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'patient_details_page.dart';

class DoctorPatientsPage extends StatefulWidget {
  final List<Map<String, dynamic>> patients;
  final void Function(Map<String, dynamic>) addPatient;

  const DoctorPatientsPage({
    super.key,
    required this.patients,
    required this.addPatient,
  });

  @override
  State<DoctorPatientsPage> createState() => _DoctorPatientsPageState();
}

class _DoctorPatientsPageState extends State<DoctorPatientsPage> {
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = 'all';

  List<Map<String, dynamic>> get _filteredPatients {
    final query = _searchController.text.trim().toLowerCase();
    return widget.patients.where((patient) {
      final name = (patient['name'] ?? '').toString().toLowerCase();
      final id = (patient['id'] ?? '').toString().toLowerCase();
      final status = (patient['status'] ?? '').toString().toLowerCase();

      final matchesQuery = query.isEmpty || name.contains(query) || id.contains(query);
      final matchesStatus =
          _statusFilter == 'all' || status == _statusFilter.toLowerCase();
      return matchesQuery && matchesStatus;
    }).toList();
  }

  void _showAddPatientDialog(BuildContext context) {
    final nameController = TextEditingController();
    final idController = TextEditingController();
    final phoneController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add Patient'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Patient Name'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: idController,
              decoration: const InputDecoration(labelText: 'Patient ID'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(labelText: 'Phone Number'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (nameController.text.trim().isEmpty || idController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Name and ID are required')),
                );
                return;
              }

              widget.addPatient({
                'id': idController.text.trim(),
                'name': nameController.text.trim(),
                'avatar': nameController.text.trim().isNotEmpty
                    ? nameController.text.trim()[0]
                    : '?',
                'condition': 'Unknown',
                'status': 'New',
                'lastRecord': '',
                'compliance': true,
                'records': [],
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Patient added (mock)!')),
              );
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredPatients = _filteredPatients;

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
          children: [
            TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Search by patient name or ID',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close),
                      ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _statusFilter == 'all',
                  onSelected: (_) => setState(() => _statusFilter = 'all'),
                ),
                ChoiceChip(
                  label: const Text('Stable'),
                  selected: _statusFilter == 'stable',
                  onSelected: (_) => setState(() => _statusFilter = 'stable'),
                ),
                ChoiceChip(
                  label: const Text('Needs Attention'),
                  selected: _statusFilter == 'needs attention',
                  onSelected: (_) => setState(() => _statusFilter = 'needs attention'),
                ),
                ChoiceChip(
                  label: const Text('New'),
                  selected: _statusFilter == 'new',
                  onSelected: (_) => setState(() => _statusFilter = 'new'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (filteredPatients.isEmpty)
              const Card(
                child: ListTile(
                  title: Text('No patients found'),
                  subtitle: Text('Try changing search/filter or add a new patient.'),
                ),
              )
            else
              ...filteredPatients.map((patient) {
                final status = (patient['status'] ?? 'Unknown').toString();
                final statusColor = status == 'Stable'
                    ? Colors.green
                    : status == 'Needs Attention'
                        ? Colors.orange
                        : Colors.blueGrey;
                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  child: ListTile(
                    title: Text(patient['name']),
                    subtitle: Text('ID: ${patient['id']}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(color: statusColor, fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.arrow_forward_ios),
                      ],
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PatientDetailsPage(patient: patient),
                        ),
                      );
                    },
                  ),
                );
              }),
          ],
        ),
        Positioned(
          bottom: 24,
          right: 24,
          child: FloatingActionButton(
            onPressed: () => _showAddPatientDialog(context),
            tooltip: 'Add Patient',
            child: const Icon(Icons.person_add),
          ),
        ),
      ],
    );
  }
} 
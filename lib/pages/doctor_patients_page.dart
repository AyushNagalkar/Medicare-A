import 'package:flutter/material.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:typed_data';
import 'patient_details_page.dart';
import 'package:url_launcher/url_launcher.dart';
import 'add_medical_record_page.dart';

class DoctorPatientsPage extends StatefulWidget {
  const DoctorPatientsPage({super.key});  // ✅ default constructor

  @override
  State<DoctorPatientsPage> createState() => _DoctorPatientsPageState();
}

class _DoctorPatientsPageState extends State<DoctorPatientsPage> {
  List<Map<String, dynamic>> _linkedPatients = [];
  List<Map<String, dynamic>> _allPatients = [];
  bool _showAll = false;
  bool _loading = true;
  String? _error;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    final doctorId = AppSession.roleEntityId;
    if (doctorId == null) {
      setState(() {
        _error = 'Doctor not logged in';
        _loading = false;
      });
      return;
    }
    try {
      final linked = await ApiService.doctorPatients(doctorId);
      final all = await ApiService.getAllPatients();
      final linkedIds = linked.map((p) => p['id']).toSet();
      final allWithLinkStatus = all.map((p) {
        p['isLinked'] = linkedIds.contains(p['id']);
        return p;
      }).toList();
      setState(() {
        _linkedPatients = linked;
        _allPatients = allWithLinkStatus;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _linkPatient(String patientId, String patientCode) async {
    final doctorId = AppSession.roleEntityId;
    if (doctorId == null) return;
    try {
      await ApiService.linkPatientToDoctor(
        doctorId: doctorId,
        patientCode: patientCode,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Patient linked successfully!')),
      );
      await _fetchData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to link patient: ${e.toString().replaceFirst('Exception: ', '')}')),
      );
    }
  }

  Future<void> _showLinkPatientDialog() async {
    final codeController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Link Patient'),
        content: TextField(
          controller: codeController,
          decoration: const InputDecoration(labelText: 'Patient Code', hintText: 'e.g., PT-12345678'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Link')),
        ],
      ),
    );
    if (result == true && codeController.text.trim().isNotEmpty) {
      await _linkPatient('', codeController.text.trim());
    }
  }

  List<Map<String, dynamic>> get _displayList {
    final source = _showAll ? _allPatients : _linkedPatients;
    final query = _searchController.text.trim().toLowerCase();
    return source.where((p) {
      final name = '${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.toLowerCase();
      final code = (p['patient_code'] ?? '').toLowerCase();
      return query.isEmpty || name.contains(query) || code.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Error: $_error'),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _fetchData, child: const Text('Retry')),
          ],
        ),
      );
    }

    final displayedPatients = _displayList;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Patients'),
        actions: [
          ToggleButtons(
            isSelected: [! _showAll, _showAll],
            onPressed: (index) => setState(() => _showAll = index == 1),
            children: const [
              Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('Linked')),
              Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('All')),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchData,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextField(
                controller: _searchController,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  hintText: 'Search by name or patient code',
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
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: displayedPatients.length,
                itemBuilder: (ctx, idx) {
                  final p = displayedPatients[idx];
                  final fullName = '${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.trim();
                  final patientCode = p['patient_code'] ?? '';
                  final recordsCount = p['records_count'] ?? 0;
                  final isLinked = p['isLinked'] ?? false;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      children: [
                        ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.blue.shade100,
                            child: Text(fullName.isNotEmpty ? fullName[0].toUpperCase() : 'P'),
                          ),
                          title: Text(fullName),
                          subtitle: Text('Code: $patientCode • Records: $recordsCount'),
                          trailing: isLinked
                              ? const Icon(Icons.link, color: Colors.green)
                              : ElevatedButton(
                                  onPressed: () => _linkPatient(p['id'], patientCode),
                                  child: const Text('Link'),
                                ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PatientDetailsPage(patient: p),
                              ),
                            );
                          },
                        ),
                        // Quick actions row
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8, right: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (isLinked)
                                TextButton.icon(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (ctx) => AddMedicalRecordPage(patientId: p['id']),
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.medication, size: 18),
                                  label: const Text('Prescribe'),
                                ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: () => _showPatientSummary(p),
                                icon: const Icon(Icons.health_and_safety, size: 18),
                                label: const Text('Summary'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showLinkPatientDialog,
        tooltip: 'Link Patient by Code',
        child: const Icon(Icons.person_add),
      ),
    );
  }

  void _showPatientSummary(Map<String, dynamic> patient) async {
    final patientId = patient['id'];
    if (patientId == null) return;
    try {
      final details = await ApiService.patientDetails(patientId);
      final recentRecords = (details['records'] as List).take(3).toList();
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (ctx) => DraggableScrollableSheet(
          expand: false,
          builder: (_, scrollCtrl) => Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Patient Summary', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const Divider(),
                const SizedBox(height: 8),
                Text('Name: ${patient['first_name']} ${patient['last_name']}'),
                Text('Patient Code: ${patient['patient_code']}'),
                Text('Email: ${patient['email'] ?? 'N/A'}'),
                const SizedBox(height: 12),
                const Text('Recent Medical Records', style: TextStyle(fontWeight: FontWeight.bold)),
                if (recentRecords.isEmpty)
                  const Text('No records found.')
                else
                  ...recentRecords.map((r) => ListTile(
                        title: Text(r['disease'] ?? 'Unknown'),
                        subtitle: Text('Diagnosed: ${r['diagnosis_date'] ?? 'N/A'}'),
                        trailing: Text(r['medicine'] ?? 'No meds'),
                      )),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PatientDetailsPage(patient: patient),
                        ),
                      );
                    },
                    child: const Text('View Full Profile'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not load patient details')));
    }
  }
}
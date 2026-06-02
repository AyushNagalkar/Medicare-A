import 'package:flutter/material.dart';
import 'add_medical_record_page.dart';
import 'package:temp/services/api_service.dart';

class PatientDetailsPage extends StatefulWidget {
  final Map<String, dynamic> patient;

  const PatientDetailsPage({super.key, required this.patient});

  @override
  State<PatientDetailsPage> createState() => _PatientDetailsPageState();
}

class _PatientDetailsPageState extends State<PatientDetailsPage> {
  bool loading = true;
  Map<String, dynamic>? patient;
  List<Map<String, dynamic>> records = [];
  List<Map<String, dynamic>> reports = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final patientId = (widget.patient['id'] ?? '').toString();
    try {
      final resp = await ApiService.patientDetails(patientId);
      if (!mounted) return;
      setState(() {
        patient = resp['patient'] as Map<String, dynamic>;
        records = (resp['records'] as List<dynamic>).cast<Map<String, dynamic>>();
        reports = (resp['reports'] as List<dynamic>).cast<Map<String, dynamic>>();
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

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final p = patient ?? widget.patient;

    return Scaffold(
      appBar: AppBar(
        title: Text('${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.trim().isEmpty
            ? (widget.patient['name'] ?? 'Patient').toString()
            : '${p['first_name']} ${p['last_name']}'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Column(
                children: [
                  Text(
                    'Patient Code: ${(p['patient_code'] ?? widget.patient['patientCode'] ?? '').toString()}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Reports', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (reports.isEmpty)
              const Card(child: ListTile(title: Text('No reports uploaded')))
            else
              ...reports.map(
                (r) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text((r['title'] ?? 'Report').toString()),
                    subtitle: Text((r['created_at'] ?? '').toString()),
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Text('Medical History', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            if (records.isEmpty)
              const Card(child: ListTile(title: Text('No medical records')))
            else
              ...records.map((record) => _MedicalRecordCard(record: record)),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddMedicalRecordPage(
                patientId: widget.patient['id'] as String?,
              ),
            ),
          );
          await _load();
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Record'),
      ),
    );
  }
}

class _MedicalRecordCard extends StatefulWidget {
  final Map<String, dynamic> record;
  const _MedicalRecordCard({required this.record});

  @override
  State<_MedicalRecordCard> createState() => _MedicalRecordCardState();
}

class _MedicalRecordCardState extends State<_MedicalRecordCard> {
  bool expanded = false;

  @override
  Widget build(BuildContext context) {
    final r = widget.record;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          ListTile(
            title: Text(r['disease']),
            subtitle: Text('Diagnosed: ${r['diagnosis_date'] ?? r['diagnosisDate']}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(expanded ? Icons.expand_less : Icons.expand_more),
                  onPressed: () => setState(() => expanded = !expanded),
                ),
              ],
            ),
          ),
          if (expanded)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Medicine: ${r['medicine']}'),
                  Text('Duration: ${r['duration']}'),
                  Text('Hospital: ${r['hospital']}'),
                  Text('Doctor: ${r['doctor_name'] ?? r['doctor']}'),
                  Text('Notes: ${r['notes']}'),
                  Text('Precautions: ${r['precautions']}'),
                  Text('Avoid: ${r['avoid']}'),
                ],
              ),
            ),
        ],
      ),
    );
  }
} 
import 'package:flutter/material.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';
import 'add_medical_record_page.dart';
import 'patient_details_page.dart';

class DoctorHomePage extends StatefulWidget {
  const DoctorHomePage({super.key});

  @override
  State<DoctorHomePage> createState() => _DoctorHomePageState();
}

class _DoctorHomePageState extends State<DoctorHomePage> {
  List<Map<String, dynamic>> _appointments = [];
  List<Map<String, dynamic>> _patients = [];
  bool _loading = true;
  String? _error;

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
      final appointments = await ApiService.doctorAppointments(doctorId);
      final patients = await ApiService.doctorPatients(doctorId);
      setState(() {
        _appointments = appointments;
        _patients = patients;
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

  Future<void> _markAppointmentDone(String appointmentId) async {
    final doctorId = AppSession.roleEntityId;
    if (doctorId == null) return;
    try {
      await ApiService.setDoctorAppointmentStatus(
        doctorId: doctorId,
        appointmentId: appointmentId,
        status: 'completed',
      );
      await _fetchData(); // refresh
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to mark as done: ${e.toString().replaceFirst('Exception: ', '')}')),
      );
    }
  }

  Future<void> _deleteAppointment(String appointmentId) async {
    final doctorId = AppSession.roleEntityId;
    if (doctorId == null) return;
    try {
      await ApiService.deleteDoctorAppointment(
        doctorId: doctorId,
        appointmentId: appointmentId,
      );
      await _fetchData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete: ${e.toString().replaceFirst('Exception: ', '')}')),
      );
    }
  }

  Future<void> _linkPatientByQR() async {
    final TextEditingController codeController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Link Patient by QR Code'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Enter the patient code from the QR scan:'),
            const SizedBox(height: 12),
            TextField(
              controller: codeController,
              decoration: const InputDecoration(
                labelText: 'Patient Code',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Link')),
        ],
      ),
    );
    if (result == true && codeController.text.trim().isNotEmpty) {
      final doctorId = AppSession.roleEntityId;
      if (doctorId == null) return;
      try {
        await ApiService.linkPatientToDoctor(
          doctorId: doctorId,
          patientCode: codeController.text.trim(),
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
  }

  Future<void> _showAddAppointmentDialog() async {
    if (_patients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No patients linked. Link a patient first.')),
      );
      return;
    }
    final selectedPatientId = ValueNotifier<String?>(null);
    final dateCtrl = TextEditingController();
    final timeCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Appointment'),
        content: StatefulBuilder(
          builder: (ctx, setStateDialog) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: 'Patient'),
                value: selectedPatientId.value,
                items: _patients.map((p) {
                  final name = '${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.trim();
                  return DropdownMenuItem(
                    value: p['id'].toString(),
                    child: Text(name),
                  );
                }).toList(),
                onChanged: (v) => selectedPatientId.value = v,
                validator: (v) => v == null ? 'Select a patient' : null,
              ),
              TextField(
                controller: dateCtrl,
                decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)'),
              ),
              TextField(
                controller: timeCtrl,
                decoration: const InputDecoration(labelText: 'Time (e.g., 10:00 AM)'),
              ),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(labelText: 'Reason'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final patientId = selectedPatientId.value;
              if (patientId == null || dateCtrl.text.isEmpty || timeCtrl.text.isEmpty || reasonCtrl.text.isEmpty) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Please fill all fields')),
                );
                return;
              }
              final doctorId = AppSession.roleEntityId;
              if (doctorId == null) return;
              try {
                await ApiService.bookAppointment(
                  patientId: patientId,
                  doctorId: doctorId,
                  appointmentDate: dateCtrl.text,
                  appointmentTime: timeCtrl.text,
                  reason: reasonCtrl.text,
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                await _fetchData();
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Appointment added!')),
                );
              } catch (e) {
                ScaffoldMessenger.of(ctx).showSnackBar(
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

  int get _upcomingCount => _appointments.where((a) => a['status'] != 'completed').length;
  int get _activePatientsCount => _patients.length;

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

    final upcoming = _appointments.where((a) => a['status'] != 'completed').toList();

    return Stack(
      children: [
        RefreshIndicator(
          onRefresh: _fetchData,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // QR Scanner Button
              ElevatedButton.icon(
                onPressed: _linkPatientByQR,
                icon: const Icon(Icons.qr_code_scanner),
                label: const Text('Link Patient by QR Code'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
              ),
              const SizedBox(height: 24),

              // Summary Cards
              Row(
                children: [
                  _buildSummaryCard('Upcoming Appointments', _upcomingCount.toString(), Icons.event, Colors.blue),
                  const SizedBox(width: 16),
                  _buildSummaryCard('Linked Patients', _activePatientsCount.toString(), Icons.people, Colors.green),
                ],
              ),
              const SizedBox(height: 24),

              // Upcoming Appointments
              Text('Upcoming Appointments', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (upcoming.isEmpty)
                const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No upcoming appointments'))),
              ...upcoming.map((appt) {
                final patientId = appt['patient_id'];
                final patientName = '${appt['patient_first_name'] ?? ''} ${appt['patient_last_name'] ?? ''}'.trim();
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CircleAvatar(child: Text(patientName.isNotEmpty ? patientName[0].toUpperCase() : 'P')),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(patientName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                              const SizedBox(height: 4),
                              Text(appt['reason'] ?? 'No reason'),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(appt['appointment_date'] ?? ''),
                                      Text(appt['appointment_time'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      ElevatedButton(
                                        onPressed: () => _markAppointmentDone(appt['id']),
                                        style: ElevatedButton.styleFrom(minimumSize: const Size(80, 32), padding: EdgeInsets.zero),
                                        child: const Text('Mark Done'),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        icon: const Icon(Icons.delete, color: Colors.red),
                                        onPressed: () => _deleteAppointment(appt['id']),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 24),

              // Linked Patients
              Text('Linked Patients', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (_patients.isEmpty)
                const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No patients linked yet'))),
              ..._patients.map((p) {
                final fullName = '${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.trim();
                final patientId = p['id'];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue.shade100,
                      child: Text(fullName.isNotEmpty ? fullName[0].toUpperCase() : 'P'),
                    ),
                    title: Text(fullName),
                    subtitle: Text('Patient Code: ${p['patient_code'] ?? ''}'),
                    trailing: ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (ctx) => AddMedicalRecordPage(patientId: patientId),
                          ),
                        );
                      },
                      child: const Text('Assign Medicine'),
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (ctx) => PatientDetailsPage(patient: p),
                        ),
                      );
                    },
                  ),
                );
              }),
              const SizedBox(height: 80),
            ],
          ),
        ),
        Positioned(
          bottom: 24,
          right: 24,
          child: FloatingActionButton(
            onPressed: _showAddAppointmentDialog,
            tooltip: 'Add Appointment',
            child: const Icon(Icons.add),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        color: color.withOpacity(0.1),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 32, color: color),
              const SizedBox(height: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:temp/main.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';

class BookAppointmentPage extends StatefulWidget {
  const BookAppointmentPage({super.key});

  @override
  State<BookAppointmentPage> createState() => _BookAppointmentPageState();
}

class _BookAppointmentPageState extends State<BookAppointmentPage> {
  bool loading = true;
  List<Map<String, dynamic>> doctors = [];
  Map<String, dynamic>? selectedDoctor;

  final TextEditingController dateController = TextEditingController();
  final TextEditingController timeController = TextEditingController();
  final TextEditingController reasonController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadDoctors();
  }

  Future<void> _loadDoctors() async {
    try {
      final list = await ApiService.listDoctors();
      if (!mounted) return;
      setState(() {
        doctors = list;
        selectedDoctor = doctors.isNotEmpty ? doctors.first : null;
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

  Future<void> _book() async {
    final patientId = AppSession.roleEntityId;
    if (patientId == null) return;
    if (selectedDoctor == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No doctors available')),
      );
      return;
    }
    if (dateController.text.trim().isEmpty ||
        timeController.text.trim().isEmpty ||
        reasonController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    try {
      await ApiService.bookAppointment(
        patientId: patientId,
        doctorId: selectedDoctor!['id'] as String,
        appointmentDate: dateController.text.trim(),
        appointmentTime: timeController.text.trim(),
        reason: reasonController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Appointment booked')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Book Appointment')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  DropdownButtonFormField<Map<String, dynamic>>(
                    value: selectedDoctor,
                    items: doctors
                        .map(
                          (d) => DropdownMenuItem(
                            value: d,
                            child: Text(
                              'Dr. ${d['first_name']} ${d['last_name']} • ${d['specialization']}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setState(() => selectedDoctor = v),
                    decoration: const InputDecoration(
                      labelText: 'Select doctor',
                      prefixIcon: Icon(Icons.medical_services_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: dateController,
                    decoration: const InputDecoration(
                      labelText: 'Date (YYYY-MM-DD)',
                      prefixIcon: Icon(Icons.calendar_today_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: timeController,
                    decoration: const InputDecoration(
                      labelText: 'Time (e.g. 10:00 AM)',
                      prefixIcon: Icon(Icons.schedule),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: reasonController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Reason',
                      prefixIcon: Icon(Icons.notes_outlined),
                    ),
                  ),
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Theme_color,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _book,
                      child: const Text('Book'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}


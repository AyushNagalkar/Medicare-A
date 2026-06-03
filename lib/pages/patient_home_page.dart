import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';
import 'package:temp/pages/book_appointment_page.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'dart:convert';
import 'package:qr_flutter/qr_flutter.dart';

class PatientHomePage extends StatefulWidget {
  const PatientHomePage({super.key});

  @override
  State<PatientHomePage> createState() => _PatientHomePageState();
}

class _PatientHomePageState extends State<PatientHomePage> {
  String patientCode = 'PT-LOCAL';
  List<Map<String, dynamic>> appointments = [];
  List<Map<String, dynamic>> reports = [];

  List<Map<String, dynamic>> medicines = [];

  void _showFullQR() {
  final qrPayload = jsonEncode({
    'patientId': AppSession.roleEntityId,
    'patientCode': patientCode,
    'userId': AppSession.user?.id,
    'name': '${AppSession.user?.firstName ?? ''} ${AppSession.user?.lastName ?? ''}'.trim(),
    'email': AppSession.user?.email,
  });
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Your QR Code'),
      content: SizedBox(
        width: 250,
        height: 250,
        child: QrImageView(
          data: qrPayload,
          version: QrVersions.auto,
          size: 250.0,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Close'),
        ),
      ],
    ),
  );
}

  void markConsumed(int index) {
    setState(() {
      medicines[index]['consumed'] = true;
      medicines[index]['streak'] += 1;
    });
  }

  final List<String> healthTips = [
    'Drink plenty of water every day!',
    'Take a short walk after meals.',
    'Eat more fruits and vegetables.',
    'Get at least 7 hours of sleep.',
    'Practice deep breathing to reduce stress.',
    'Wash your hands regularly.',
    'Limit sugary drinks and snacks.',
  ];
  String? todayTip;

  @override
  void initState() {
    super.initState();
    todayTip = (healthTips..shuffle()).first;
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    final patientId = AppSession.roleEntityId;
    if (patientId == null) return;

    try {
      final response = await ApiService.getPatientDashboard(patientId);
      final reminderRows =
          (response['reminders'] as List<dynamic>? ?? [])
              .cast<Map<String, dynamic>>();
      final patient = response['patient'] as Map<String, dynamic>? ?? {};
      final tips = (response['tips'] as List<dynamic>? ?? []).cast<String>();

      if (!mounted) return;
      setState(() {
        patientCode = (patient['patient_code'] as String?) ?? patientCode;
        if (reminderRows.isNotEmpty) {
          medicines = reminderRows
              .map(
                (row) => {
                  'name': row['medicine_name'],
                  'time': row['reminder_time'],
                  'consumed': row['consumed'] ?? false,
                  'streak': row['streak'] ?? 0,
                },
              )
              .toList();
        }
        if (tips.isNotEmpty) {
          todayTip = (tips..shuffle()).first;
        }
        appointments =
            (response['appointments'] as List<dynamic>? ?? [])
                .cast<Map<String, dynamic>>();
        reports =
            (response['reports'] as List<dynamic>? ?? [])
                .cast<Map<String, dynamic>>();
      });
    } catch (_) {
      // Keep local fallback demo data when backend is not reachable.
    }
  }

  Future<void> _uploadReport() async {
  final patientId = AppSession.roleEntityId;
  if (patientId == null) return;

  // 'withData: true' is essential to get file bytes on the web.
  final FilePickerResult? result = await FilePicker.platform.pickFiles(
    withData: true,
  );
  if (result == null || result.files.isEmpty) return;

  // Get the first selected file
  final PlatformFile pickedFile = result.files.single;

  // Check if we have file bytes. On web, it will always be non-null because we used 'withData: true'.
  if (pickedFile.bytes == null) {
    print('No file bytes available');
    return;
  }

  final fileName = pickedFile.name;
  final fileBytes = pickedFile.bytes!;

  final titleController = TextEditingController(text: fileName);
  if (!mounted) return;
  final title = await showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Report title'),
      content: TextField(
        controller: titleController,
        decoration: const InputDecoration(labelText: 'Title'),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, titleController.text.trim()),
          child: const Text('Upload'),
        ),
      ],
    ),
  );
  if (title == null || title.isEmpty) return;

  try {
    // Pass the bytes, fileName, and title to the ApiService
    await ApiService.uploadReportWithBytes(
      patientId: patientId,
      title: title,
      fileBytes: fileBytes,
      fileName: fileName,
    );
    await _loadDashboard();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Report uploaded successfully!')),
    );
  } catch (e) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
    );
  }
}

  void _showMedicalHistoryDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reports & Documents'),
        content: SizedBox(
          width: 380,
          child: reports.isEmpty
              ? const Text('No reports uploaded yet.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: reports.length,
                  itemBuilder: (context, i) {
                    final r = reports[i];
                    return ListTile(
                      leading: const Icon(Icons.description_outlined),
                      title: Text((r['title'] ?? 'Report').toString()),
                      subtitle: Text((r['created_at'] ?? '').toString()),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(context);
              await _uploadReport();
            },
            icon: const Icon(Icons.upload_file),
            label: const Text('Upload'),
          ),
        ],
      ),
    );
  }

  Future<void> _openBooking() async {
    final changed = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const BookAppointmentPage()),
    );
    if (changed == true) {
      await _loadDashboard();
    }
  }

  @override
  Widget build(BuildContext context) {
    final qrPayload = jsonEncode({
      'patientId': AppSession.roleEntityId,
      'patientCode': patientCode,
      'userId': AppSession.user?.id,
      'name':
          '${AppSession.user?.firstName ?? ''} ${AppSession.user?.lastName ?? ''}'
              .trim(),
      'email': AppSession.user?.email,
    });
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // QR Code and Medical History
Card(
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
  elevation: 4,
  color: Colors.white,
  child: Padding(
    padding: const EdgeInsets.all(16.0),
    child: Row(
      children: [
        GestureDetector(
          onTap: _showFullQR,
          child: Container(
            width: 90,
            height: 90,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.shade100, width: 2),
            ),
            child: Center(
              child: QrImageView(
                data: qrPayload,
                size: 78,
                version: QrVersions.auto,
              ),
            ),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Patient ID: $patientCode',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(height: 8),
              ElevatedButton.icon(
                onPressed: _showMedicalHistoryDialog,
                icon: const Icon(Icons.folder_open),
                label: const Text('Reports & Docs'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  ),
),
            const SizedBox(height: 20),
            // Appointment Booking
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 4,
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      color: Colors.deepPurple,
                      size: 40,
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Book a Doctor Appointment',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          ElevatedButton.icon(
                            onPressed: _openBooking,
                            icon: const Icon(Icons.add),
                            label: const Text('Book Appointment'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.deepPurple,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Health Tip
            Card(
              color: Colors.blue.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 2,
              child: ListTile(
                leading: const Icon(Icons.tips_and_updates, color: Colors.blue),
                title: const Text('Daily Health Tip'),
                subtitle: Text(todayTip ?? ''),
                trailing: IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'New Tip',
                  onPressed: () {
                    setState(() {
                      todayTip = (healthTips..shuffle()).first;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Achievements
            Card(
              color: Colors.orange.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 2,
              child: ListTile(
                leading: const Icon(Icons.emoji_events, color: Colors.orange),
                title: const Text('Achievements'),
                subtitle: const Text(
                  'Medicine Streak: 5 days\nHealth Tips Read: 3',
                ),
                trailing: const Icon(Icons.star, color: Colors.amber),
              ),
            ),
            const SizedBox(height: 16),
            // Motivation
            Card(
              color: Colors.purple.shade50,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 2,
              child: ListTile(
                leading: const Icon(Icons.format_quote, color: Colors.purple),
                title: const Text('Motivation'),
                subtitle: const Text('"The greatest wealth is health."'),
              ),
            ),
            const SizedBox(height: 24),
            if (appointments.isNotEmpty) ...[
              Text(
                'Upcoming Appointments',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...appointments.map(
                (appt) => Card(
                  child: ListTile(
                    leading: const Icon(Icons.event_available),
                    title: Text(
                      'Dr. ${(appt['doctor_first_name'] ?? '').toString()} ${(appt['doctor_last_name'] ?? '').toString()}',
                    ),
                    subtitle: Text(
                      '${appt['appointment_date']} • ${appt['appointment_time']}\n${appt['reason']}',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            // Reminders
            Text(
              'Today\'s Reminders',
              style: Theme.of(context).textTheme.titleMedium,
            ),

            SizedBox(
              height: medicines.length * 100, // Rough estimate: 100 per item
              child: ListView.builder(
                itemCount: medicines.length,
                itemBuilder: (context, index) {
                  final med = medicines[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Icon(
                        Icons.medication,
                        color: med['consumed'] ? Colors.green : Colors.red,
                      ),
                      title: Text(med['name']),
                      subtitle: Text(
                        'Time: ${med['time']}\nStreak: ${med['streak']} days',
                      ),
                      trailing: med['consumed']
                          ? const Icon(Icons.check, color: Colors.green)
                          : ElevatedButton(
                              onPressed: () => markConsumed(index),
                              child: const Text('Mark Consumed'),
                            ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

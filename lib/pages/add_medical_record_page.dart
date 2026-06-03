import 'package:flutter/material.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';

class AddMedicalRecordPage extends StatefulWidget {
  final String? patientId;

  const AddMedicalRecordPage({super.key, this.patientId});

  @override
  State<AddMedicalRecordPage> createState() => _AddMedicalRecordPageState();
}

class _AddMedicalRecordPageState extends State<AddMedicalRecordPage> {
  final _formKey = GlobalKey<FormState>();
  final _diseaseController = TextEditingController();
  final _diagnosisDateController = TextEditingController();
  final _medicineController = TextEditingController();
  final _durationController = TextEditingController();
  final _hospitalController = TextEditingController();
  final _doctorNameController = TextEditingController();
  final _notesController = TextEditingController();
  final _precautionsController = TextEditingController();
  final _avoidController = TextEditingController();

  bool _addReminder = false;
  String _reminderTime = "08:00 AM";
  bool _notifyFamily = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _prefillDoctorName();
  }

  Future<void> _prefillDoctorName() async {
    final user = AppSession.user;
    if (user != null && user.firstName != null && user.lastName != null) {
      _doctorNameController.text = 'Dr. ${user.firstName} ${user.lastName}';
    } else {
      final doctorId = AppSession.roleEntityId;
      if (doctorId != null) {
        try {
          final profile = await ApiService.getDoctorProfile(doctorId);
          if (mounted && profile['first_name'] != null) {
            _doctorNameController.text = 'Dr. ${profile['first_name']} ${profile['last_name']}';
          }
        } catch (_) {}
      }
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      _diagnosisDateController.text = picked.toIso8601String().split('T').first;
    }
  }

  Future<void> _selectReminderTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _reminderTime == "08:00 AM"
          ? const TimeOfDay(hour: 8, minute: 0)
          : _parseTimeOfDay(_reminderTime),
    );
    if (picked != null) {
      setState(() {
        _reminderTime = picked.format(context);
      });
    }
  }

  TimeOfDay _parseTimeOfDay(String time) {
    final format = MaterialLocalizations.of(context).timeOfDayFormat;
    return TimeOfDay.fromDateTime(DateTime.parse("2000-01-01 $time"));
  }

  Future<void> _saveRecord() async {
    if (!_formKey.currentState!.validate()) return;
    final patientId = widget.patientId;
    if (patientId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Patient context missing.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      // Save medical record
      await ApiService.addMedicalRecord(
        patientId: patientId,
        doctorId: AppSession.roleEntityId,
        disease: _diseaseController.text.trim(),
        diagnosisDate: _diagnosisDateController.text.trim(),
        medicine: _medicineController.text.trim(),
        duration: _durationController.text.trim(),
        hospital: _hospitalController.text.trim(),
        doctorName: _doctorNameController.text.trim(),
        notes: _notesController.text.trim(),
        precautions: _precautionsController.text.trim(),
        avoid: _avoidController.text.trim(),
      );

      // Optionally create a reminder
      if (_addReminder && _medicineController.text.trim().isNotEmpty) {
        await ApiService.addReminder(
          patientId: patientId,
          medicineName: _medicineController.text.trim(),
          reminderTime: _reminderTime,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Medical record saved!')),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Medical Record')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildTextField(_diseaseController, 'Disease/Condition', Icons.medical_services, true),
                    const SizedBox(height: 12),
                    _buildDateField(),
                    const SizedBox(height: 12),
                    _buildTextField(_medicineController, 'Medicine Assigned', Icons.medication, true),
                    const SizedBox(height: 12),
                    _buildTextField(_durationController, 'Treatment Duration', Icons.timer),
                    const SizedBox(height: 12),
                    _buildTextField(_hospitalController, 'Hospital Name', Icons.local_hospital),
                    const SizedBox(height: 12),
                    _buildTextField(_doctorNameController, 'Doctor\'s Name', Icons.person),
                    const SizedBox(height: 12),
                    _buildTextField(_notesController, 'Extra Notes', Icons.note),
                    const SizedBox(height: 12),
                    _buildTextField(_precautionsController, 'Precautions to Take', Icons.warning),
                    const SizedBox(height: 12),
                    _buildTextField(_avoidController, 'Foods/Activities to Avoid', Icons.block),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Reminder section
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    value: _addReminder,
                    onChanged: (val) => setState(() => _addReminder = val),
                    title: const Text('Add Medicine Reminder'),
                    subtitle: const Text('Remind patient to take this medicine'),
                    secondary: const Icon(Icons.alarm),
                  ),
                  if (_addReminder)
                    ListTile(
                      leading: const Icon(Icons.access_time),
                      title: const Text('Reminder Time'),
                      subtitle: Text(_reminderTime),
                      onTap: _selectReminderTime,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            SwitchListTile(
              value: _notifyFamily,
              onChanged: (val) => setState(() => _notifyFamily = val),
              title: const Text('Notify Family of Diagnosis'),
              secondary: const Icon(Icons.family_restroom),
            ),
            const SizedBox(height: 24),

            ElevatedButton.icon(
              onPressed: _isSaving ? null : _saveRecord,
              icon: _isSaving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save),
              label: Text(_isSaving ? 'Saving...' : 'Save Record'),
              style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, IconData icon, [bool required = false]) {
    return TextFormField(
      controller: ctrl,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        border: const OutlineInputBorder(),
      ),
      validator: required ? (v) => v!.isEmpty ? '$label is required' : null : null,
    );
  }

  Widget _buildDateField() {
    return TextFormField(
      controller: _diagnosisDateController,
      readOnly: true,
      onTap: _selectDate,
      decoration: InputDecoration(
        labelText: 'Date of Diagnosis',
        prefixIcon: const Icon(Icons.calendar_today),
        border: const OutlineInputBorder(),
      ),
      validator: (v) => v!.isEmpty ? 'Please select a date' : null,
    );
  }

  @override
  void dispose() {
    _diseaseController.dispose();
    _diagnosisDateController.dispose();
    _medicineController.dispose();
    _durationController.dispose();
    _hospitalController.dispose();
    _doctorNameController.dispose();
    _notesController.dispose();
    _precautionsController.dispose();
    _avoidController.dispose();
    super.dispose();
  }
}
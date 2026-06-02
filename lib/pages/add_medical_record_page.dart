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
  final TextEditingController _diseaseController = TextEditingController();
  final TextEditingController _diagnosisDateController = TextEditingController();
  final TextEditingController _medicineController = TextEditingController();
  final TextEditingController _durationController = TextEditingController();
  final TextEditingController _hospitalController = TextEditingController();
  final TextEditingController _doctorNameController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _precautionsController = TextEditingController();
  final TextEditingController _avoidController = TextEditingController();
  bool notifyFamily = false;
  String? _selectedReport;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Medical Record'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _diseaseController,
                decoration: const InputDecoration(labelText: 'Disease/Condition'),
                validator: (value) => value!.isEmpty ? 'Please enter a condition' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _diagnosisDateController,
                decoration: const InputDecoration(labelText: 'Date of Diagnosis'),
                validator: (value) => value!.isEmpty ? 'Please enter a date' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _medicineController,
                decoration: const InputDecoration(labelText: 'Medicine Assigned'),
                validator: (value) => value!.isEmpty ? 'Please enter a medicine' : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _durationController,
                decoration: const InputDecoration(labelText: 'Treatment Duration'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _hospitalController,
                decoration: const InputDecoration(labelText: 'Hospital Name'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _doctorNameController,
                decoration: const InputDecoration(labelText: 'Doctor\'s Name'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _notesController,
                decoration: const InputDecoration(labelText: 'Extra Notes'),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _precautionsController,
                decoration: const InputDecoration(labelText: 'Precautions to Take'),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _avoidController,
                decoration: const InputDecoration(labelText: 'Foods/Activities to Avoid'),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _selectedReport = 'new_report_${DateTime.now().millisecondsSinceEpoch}.pdf';
                      });
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Selected: $_selectedReport')),
                      );
                    },
                    icon: const Icon(Icons.attach_file),
                    label: const Text('Add Report'),
                  ),
                  const SizedBox(width: 16),
                  if (_selectedReport != null)
                    Expanded(child: Text(_selectedReport!, overflow: TextOverflow.ellipsis)),
                ],
              ),
              const SizedBox(height: 24),
              SwitchListTile(
                value: notifyFamily,
                onChanged: (val) => setState(() => notifyFamily = val),
                title: const Text('Notify Family of Diagnosis'),
              ),
              const SizedBox(height: 32),
              ElevatedButton(
                onPressed: () async {
                  if (!_formKey.currentState!.validate()) return;

                  final patientId = widget.patientId;
                  if (patientId == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Patient context missing.')),
                    );
                    return;
                  }

                  try {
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
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Medical record saved!')),
                    );
                    Navigator.pop(context);
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          e.toString().replaceFirst('Exception: ', ''),
                        ),
                      ),
                    );
                  }
                },
                child: const Text('Save Record'),
              ),
            ],
          ),
        ),
      ),
    );
  }
} 
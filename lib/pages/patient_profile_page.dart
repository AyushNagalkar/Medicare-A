import 'package:flutter/material.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';
import 'dart:convert';
import 'package:qr_flutter/qr_flutter.dart';

class PatientProfilePage extends StatefulWidget {
  const PatientProfilePage({super.key});

  @override
  State<PatientProfilePage> createState() => _PatientProfilePageState();
}

class _PatientProfilePageState extends State<PatientProfilePage> {
  bool _loading = true;
  Map<String, int> _stats = {};
  String _firstName = '';
  String _lastName = '';
  String _email = '';
  String _patientCode = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final patientId = AppSession.roleEntityId;
    if (patientId == null) return;
    try {
      final stats = await ApiService.getPatientStats(patientId);
      final dashboard = await ApiService.getPatientDashboard(patientId);
      final patient = dashboard['patient'] as Map<String, dynamic>;
      setState(() {
        _stats = stats;
        _firstName = patient['first_name'] ?? '';
        _lastName = patient['last_name'] ?? '';
        _email = patient['email'] ?? '';
        _patientCode = patient['patient_code'] ?? '';
        _loading = false;
      });
    } catch (e) {
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _editProfile() async {
    final firstNameCtrl = TextEditingController(text: _firstName);
    final lastNameCtrl = TextEditingController(text: _lastName);
    final emailCtrl = TextEditingController(text: _email);
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: firstNameCtrl, decoration: const InputDecoration(labelText: 'First Name')),
            TextField(controller: lastNameCtrl, decoration: const InputDecoration(labelText: 'Last Name')),
            TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email'), keyboardType: TextInputType.emailAddress),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (result == true) {
      final patientId = AppSession.roleEntityId;
      if (patientId == null) return;
      try {
        await ApiService.updatePatientProfile(
          patientId,
          firstName: firstNameCtrl.text.trim(),
          lastName: lastNameCtrl.text.trim(),
          email: emailCtrl.text.trim(),
        );
        await _loadData();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated')));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _changePassword() async {
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: oldCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Old Password')),
            TextField(controller: newCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'New Password')),
            TextField(controller: confirmCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Confirm New Password')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Update')),
        ],
      ),
    );
    if (result == true) {
      if (newCtrl.text != confirmCtrl.text) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Passwords do not match')));
        return;
      }
      final patientId = AppSession.roleEntityId;
      if (patientId == null) return;
      try {
        await ApiService.changePatientPassword(patientId, oldCtrl.text, newCtrl.text);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Password changed')));
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  void _showQR() {
    final qrPayload = {
      'patientId': AppSession.roleEntityId,
      'patientCode': _patientCode,
      'userId': AppSession.user?.id,
      'name': '$_firstName $_lastName'.trim(),
      'email': _email,
    };
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Your QR Code'),
        content: SizedBox(
          width: 200,
          height: 200,
          child: QrImageView(
            data: jsonEncode(qrPayload),
            version: QrVersions.auto,
            size: 200.0,
          ),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Profile header card
          Card(
            elevation: 6,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.blue.shade100,
                    child: Text(
                      _firstName.isNotEmpty ? _firstName[0].toUpperCase() : 'P',
                      style: const TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: Colors.blue),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text('$_firstName $_lastName', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(_email, style: const TextStyle(fontSize: 14, color: Colors.grey)),
                  const SizedBox(height: 4),
                  Text('Patient Code: $_patientCode', style: const TextStyle(fontSize: 14, color: Colors.blue)),
                  const SizedBox(height: 16),
                  // ✅ Wrap buttons to prevent overflow
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _editProfile,
                        icon: const Icon(Icons.edit),
                        label: const Text('Edit'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _changePassword,
                        icon: const Icon(Icons.lock),
                        label: const Text('Change Password'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _showQR,
                        icon: const Icon(Icons.qr_code),
                        label: const Text('QR Code'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Statistics title
          const Text('Health Statistics', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          // ✅ Single row with 4 stat cards using Row + Expanded
          Row(
            children: [
              Expanded(child: _statCard(Icons.calendar_today, 'Appointments', _stats['appointments'] ?? 0, Colors.purple)),
              const SizedBox(width: 12),
              Expanded(child: _statCard(Icons.medication, 'Reminders', _stats['reminders'] ?? 0, Colors.green)),
              const SizedBox(width: 12),
              Expanded(child: _statCard(Icons.description, 'Reports', _stats['reports'] ?? 0, Colors.orange)),
              const SizedBox(width: 12),
              Expanded(child: _statCard(Icons.folder, 'Medical Records', _stats['records'] ?? 0, Colors.blue)),
            ],
          ),
          const SizedBox(height: 24),
          // Logout button
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () {
                AppSession.clear();
                Navigator.pushReplacementNamed(context, '/login');
              },
              icon: const Icon(Icons.logout, color: Colors.red),
              label: const Text('Logout', style: TextStyle(color: Colors.red)),
              style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.red)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(IconData icon, String label, int count, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4), // reduced horizontal padding
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color), // slightly smaller icon for better fit
            const SizedBox(height: 6),
            Text(count.toString(), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), // reduced font size
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)), // smaller label
          ],
        ),
      ),
    );
  }
}
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';
import 'app_theme.dart';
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
      await _fetchData();
    } catch (e) {
      _showSnackBar('Failed to mark as done: ${e.toString().replaceFirst('Exception: ', '')}');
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
      _showSnackBar('Failed to delete: ${e.toString().replaceFirst('Exception: ', '')}');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _scanQRCode() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const _QrScannerScreen()),
    );
    if (result != null && result.isNotEmpty) {
      final doctorId = AppSession.roleEntityId;
      if (doctorId == null) return;
      try {
        await ApiService.linkPatientToDoctor(
          doctorId: doctorId,
          patientCode: result,
        );
        _showSnackBar('Patient linked successfully!');
        await _fetchData();
      } catch (e) {
        _showSnackBar('Failed to link patient: ${e.toString().replaceFirst('Exception: ', '')}');
      }
    }
  }

  Future<void> _showAddAppointmentDialog() async {
    if (_patients.isEmpty) {
      _showSnackBar('No patients linked. Link a patient first.');
      return;
    }
    final selectedPatientId = ValueNotifier<String?>(null);
    final dateCtrl = TextEditingController();
    final timeCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusMD)),
        title: const Text('Add Appointment', style: TextStyle(color: kTextPrimary)),
        content: StatefulBuilder(
          builder: (ctx, setStateDialog) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                decoration: InputDecoration(
                  labelText: 'Patient',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(kRadiusSM)),
                ),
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
              const SizedBox(height: 12),
              TextField(
                controller: dateCtrl,
                decoration: InputDecoration(
                  labelText: 'Date (YYYY-MM-DD)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(kRadiusSM)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: timeCtrl,
                decoration: InputDecoration(
                  labelText: 'Time (e.g., 10:00 AM)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(kRadiusSM)),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: reasonCtrl,
                decoration: InputDecoration(
                  labelText: 'Reason',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(kRadiusSM)),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: kTextSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              final patientId = selectedPatientId.value;
              if (patientId == null || dateCtrl.text.isEmpty || timeCtrl.text.isEmpty || reasonCtrl.text.isEmpty) {
                _showSnackBar('Please fill all fields');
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
                _showSnackBar('Appointment added!');
              } catch (e) {
                _showSnackBar(e.toString().replaceFirst('Exception: ', ''));
              }
            },
            style: kPrimaryButtonStyle.copyWith(minimumSize: const MaterialStatePropertyAll(Size(80, 40))),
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
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: kPrimary));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Error: $_error', style: const TextStyle(color: kDanger)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _fetchData, style: kPrimaryButtonStyle, child: const Text('Retry')),
          ],
        ),
      );
    }

    final upcoming = _appointments.where((a) => a['status'] != 'completed').toList();

    return Scaffold(
      backgroundColor: kSurface,
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddAppointmentDialog,
        tooltip: 'Add Appointment',
        backgroundColor: kPrimary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: RefreshIndicator(
        color: kPrimary,
        onRefresh: _fetchData,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(20, 56, 20, 20),
                decoration: const BoxDecoration(
                  gradient: kHeaderGradient,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Doctor Dashboard',
                      style: kDisplayStyle.copyWith(fontSize: 28),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Manage appointments & patients',
                      style: TextStyle(color: Colors.white.withOpacity(0.85), fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  ElevatedButton.icon(
                    onPressed: _scanQRCode,
                    icon: const Icon(Icons.qr_code_scanner, color: Colors.white),
                    label: const Text('Link Patient by QR Code'),
                    style: kPrimaryButtonStyle.copyWith(
                      padding: const MaterialStatePropertyAll(EdgeInsets.symmetric(vertical: 14)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      _buildStatCard('Upcoming', _upcomingCount.toString(), Icons.event, kPrimary),
                      const SizedBox(width: 12),
                      _buildStatCard('Patients', _activePatientsCount.toString(), Icons.people, kAccent),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildSectionHeader('Upcoming Appointments', Icons.schedule),
                  const SizedBox(height: 12),
                  if (upcoming.isEmpty)
                    _buildEmptyState('No upcoming appointments', Icons.event_busy)
                  else
                    ...upcoming.map((appt) => _buildAppointmentCard(appt)),
                  const SizedBox(height: 24),
                  _buildSectionHeader('Linked Patients', Icons.family_restroom),
                  const SizedBox(height: 12),
                  if (_patients.isEmpty)
                    _buildEmptyState('No patients linked yet', Icons.people_outline)
                  else
                    ..._patients.map((p) => _buildPatientCard(p)),
                  const SizedBox(height: 80), // Fixed: was height(80)
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(kRadiusMD),
          boxShadow: kCardShadow,
          border: Border.all(color: kBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 12),
            Text(value, style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: color)),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(color: kTextSecondary, fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: kPrimary, size: 22),
        const SizedBox(width: 8),
        Text(title, style: kHeadingStyle.copyWith(fontSize: 18)),
      ],
    );
  }

  Widget _buildAppointmentCard(Map<String, dynamic> appt) {
    final patientName = '${appt['patient_first_name'] ?? ''} ${appt['patient_last_name'] ?? ''}'.trim();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(kRadiusMD),
        boxShadow: kCardShadow,
        border: Border.all(color: kBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: kPrimaryPale,
                  child: Text(patientName.isNotEmpty ? patientName[0].toUpperCase() : 'P',
                      style: const TextStyle(color: kPrimary)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(patientName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: kTextPrimary)),
                      const SizedBox(height: 2),
                      Text(appt['reason'] ?? 'No reason', style: const TextStyle(color: kTextSecondary, fontSize: 13)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(appt['appointment_date'] ?? '', style: const TextStyle(color: kTextSecondary, fontSize: 13)),
                    const SizedBox(height: 2),
                    Text(appt['appointment_time'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, color: kPrimaryLight)),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  onPressed: () => _markAppointmentDone(appt['id']),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kSuccess,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    minimumSize: const Size(90, 36),
                  ),
                  child: const Text('Mark Done'),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => _deleteAppointment(appt['id']),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: kDanger),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    minimumSize: const Size(80, 36),
                  ),
                  child: const Text('Delete', style: TextStyle(color: kDanger)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientCard(Map<String, dynamic> patient) {
    final fullName = '${patient['first_name'] ?? ''} ${patient['last_name'] ?? ''}'.trim();
    final patientId = patient['id'];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(kRadiusMD),
        boxShadow: kCardShadow,
        border: Border.all(color: kBorder),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(12),
        leading: CircleAvatar(
          backgroundColor: kPrimaryPale,
          child: Text(fullName.isNotEmpty ? fullName[0].toUpperCase() : 'P', style: const TextStyle(color: kPrimary, fontWeight: FontWeight.bold)),
        ),
        title: Text(fullName, style: const TextStyle(fontWeight: FontWeight.w600, color: kTextPrimary)),
        subtitle: Text('Code: ${patient['patient_code'] ?? ''}', style: const TextStyle(color: kTextSecondary, fontSize: 12)),
        trailing: SizedBox(
          width: 120,
          child: Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddMedicalRecordPage(patientId: patientId))),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                  ),
                  child: const Text('Med', style: TextStyle(fontSize: 12)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PatientDetailsPage(patient: patient))),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: kPrimaryLight),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                  ),
                  child: const Text('View', style: TextStyle(fontSize: 12, color: kPrimaryLight)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String message, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(kRadiusMD),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        children: [
          Icon(icon, color: kTextHint, size: 48),
          const SizedBox(height: 12),
          Text(message, style: const TextStyle(color: kTextSecondary, fontSize: 14)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------
// QR Scanner Screen using mobile_scanner (with JSON decoding)
// ---------------------------------------------------------------------
class _QrScannerScreen extends StatefulWidget {
  const _QrScannerScreen();

  @override
  State<_QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<_QrScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  bool _isProcessing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Patient QR Code'),
        backgroundColor: kPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: (capture) async {
              if (_isProcessing) return;
              final barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                final rawValue = barcode.rawValue;
                if (rawValue != null) {
                  _isProcessing = true;
                  String patientCode;
                  try {
                    // Try to parse as JSON, else use raw value
                    final decoded = jsonDecode(rawValue);
                    if (decoded is Map<String, dynamic>) {
                      patientCode = decoded['patientCode'] ?? decoded['patient_code'] ?? rawValue;
                    } else {
                      patientCode = rawValue;
                    }
                  } catch (_) {
                    patientCode = rawValue;
                  }
                  if (mounted) Navigator.pop(context, patientCode);
                  _isProcessing = false;
                  break;
                }
              }
            },
          ),
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 32),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black87,
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.qr_code_scanner, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text('Position QR code inside the frame', style: TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _controller.toggleTorch(),
        child: const Icon(Icons.flashlight_on),
      ),
    );
  }
}
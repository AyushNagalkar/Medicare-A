import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';
import 'package:temp/pages/book_appointment_page.dart';
import 'package:file_picker/file_picker.dart';
import 'app_theme.dart';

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

  final List<String> healthTips = [
    'Drink at least 8 glasses of water daily.',
    'Take a short walk after meals.',
    'Eat more fruits and vegetables.',
    'Get at least 7 hours of sleep each night.',
    'Practice deep breathing to reduce stress.',
    'Wash your hands regularly.',
    'Limit sugary drinks and processed snacks.',
  ];
  String? todayTip;

  @override
  void initState() {
    super.initState();
    todayTip = (List.from(healthTips)..shuffle()).first;
    _loadDashboard();
  }

  Future<void> _loadDashboard() async {
    final patientId = AppSession.roleEntityId;
    if (patientId == null) return;
    try {
      final response = await ApiService.getPatientDashboard(patientId);
      final reminderRows = (response['reminders'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      final patient = response['patient'] as Map<String, dynamic>? ?? {};
      final tips = (response['tips'] as List<dynamic>? ?? []).cast<String>();
      if (!mounted) return;
      setState(() {
        patientCode = (patient['patient_code'] as String?) ?? patientCode;
        if (reminderRows.isNotEmpty) {
          medicines = reminderRows.map((row) => {
            'name': row['medicine_name'],
            'time': row['reminder_time'],
            'consumed': row['consumed'] ?? false,
            'streak': row['streak'] ?? 0,
          }).toList();
        }
        if (tips.isNotEmpty) todayTip = (List.from(tips)..shuffle()).first;
        appointments = (response['appointments'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
        reports = (response['reports'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      });
    } catch (_) {}
  }

  void markConsumed(int index) {
    setState(() {
      medicines[index]['consumed'] = true;
      medicines[index]['streak'] = (medicines[index]['streak'] ?? 0) + 1;
    });
  }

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
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusLG)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Your Patient QR Code', style: kHeadingStyle),
              const SizedBox(height: 8),
              Text('Show this to your doctor', style: kSubheadingStyle),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(kRadiusMD),
                  boxShadow: kCardShadow,
                ),
                child: QrImageView(data: qrPayload, size: 220, version: QrVersions.auto),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: kPrimaryPale,
                  borderRadius: BorderRadius.circular(kRadiusSM),
                ),
                child: Text(
                  patientCode,
                  style: const TextStyle(
                    color: kPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: kPrimaryButtonStyle,
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _uploadReport() async {
    final patientId = AppSession.roleEntityId;
    if (patientId == null) return;
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null || result.files.isEmpty) return;
    final pickedFile = result.files.single;
    if (pickedFile.bytes == null) return;
    final titleController = TextEditingController(text: pickedFile.name);
    if (!mounted) return;
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusLG)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Report Title', style: kHeadingStyle),
              const SizedBox(height: 16),
              TextField(
                controller: titleController,
                cursorColor: kPrimary,
                decoration: kInputDecoration(label: 'Title', icon: Icons.description_outlined),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: kBorder),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusMD)),
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: const Text('Cancel', style: TextStyle(color: kTextSecondary)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: kPrimaryButtonStyle,
                      onPressed: () => Navigator.pop(ctx, titleController.text.trim()),
                      child: const Text('Upload'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (title == null || title.isEmpty) return;
    try {
      await ApiService.uploadReportWithBytes(
        patientId: patientId,
        title: title,
        fileBytes: pickedFile.bytes!,
        fileName: pickedFile.name,
      );
      await _loadDashboard();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report uploaded successfully!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
        );
      }
    }
  }

  void _showMedicalHistoryDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusLG)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Reports & Documents', style: kHeadingStyle),
              const SizedBox(height: 16),
              reports.isEmpty
                  ? _emptyState('No reports uploaded yet.', Icons.folder_open_outlined)
                  : SizedBox(
                      height: 280,
                      child: ListView.separated(
                        shrinkWrap: true,
                        itemCount: reports.length,
                        separatorBuilder: (_, __) => const Divider(height: 1, color: kBorder),
                        itemBuilder: (ctx, i) {
                          final r = reports[i];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
                            leading: Container(
                              width: 40, height: 40,
                              decoration: BoxDecoration(
                                color: kPrimaryPale,
                                borderRadius: BorderRadius.circular(kRadiusXS),
                              ),
                              child: const Icon(Icons.description_outlined, color: kPrimary, size: 20),
                            ),
                            title: Text(
                              (r['title'] ?? 'Report').toString(),
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                            ),
                            subtitle: Text(
                              (r['created_at'] ?? '').toString(),
                              style: const TextStyle(color: kTextSecondary, fontSize: 12),
                            ),
                          );
                        },
                      ),
                    ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: kBorder),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(kRadiusMD)),
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: const Text('Close', style: TextStyle(color: kTextSecondary)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: kPrimaryButtonStyle,
                      onPressed: () async {
                        Navigator.pop(ctx);
                        await _uploadReport();
                      },
                      icon: const Icon(Icons.upload_file, size: 18),
                      label: const Text('Upload'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openBooking() async {
    final changed = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const BookAppointmentPage()),
    );
    if (changed == true) await _loadDashboard();
  }

  String get _patientName =>
      '${AppSession.user?.firstName ?? ''} ${AppSession.user?.lastName ?? ''}'.trim();

  @override
  Widget build(BuildContext context) {
    final qrPayload = jsonEncode({
      'patientId': AppSession.roleEntityId,
      'patientCode': patientCode,
      'userId': AppSession.user?.id,
      'name': _patientName,
      'email': AppSession.user?.email,
    });

    return Scaffold(
      backgroundColor: kSurface,
      body: RefreshIndicator(
        color: kPrimary,
        onRefresh: _loadDashboard,
        child: CustomScrollView(
          slivers: [
            // ── App bar / header ──────────────────
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: kHeaderGradient,
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(32),
                    bottomRight: Radius.circular(32),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Good day,',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.80),
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _patientName.isEmpty ? 'Patient' : _patientName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // QR badge
                        GestureDetector(
                          onTap: _showFullQR,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.15),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(11),
                              child: QrImageView(
                                data: qrPayload,
                                size: 64,
                                version: QrVersions.auto,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Patient ID pill
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.badge_outlined, color: Colors.white, size: 15),
                              const SizedBox(width: 6),
                              Text(
                                patientCode,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        GestureDetector(
                          onTap: _showMedicalHistoryDialog,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.folder_open_outlined, color: Colors.white, size: 15),
                                SizedBox(width: 6),
                                Text(
                                  'Reports',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([

                  // ── Book Appointment ──────────────
                  _sectionLabel('Quick Actions'),
                  const SizedBox(height: 10),
                  _bookAppointmentCard(),

                  const SizedBox(height: 20),

                  // ── Health tip ────────────────────
                  _sectionLabel('Today\'s Tip'),
                  const SizedBox(height: 10),
                  _healthTipCard(),

                  const SizedBox(height: 20),

                  // ── Stats row ─────────────────────
                  Row(
                    children: [
                      Expanded(child: _statCard('Streak', '${_maxStreak} days', Icons.local_fire_department, const Color(0xFFF57F17))),
                      const SizedBox(width: 12),
                      Expanded(child: _statCard('Reports', '${reports.length}', Icons.folder_outlined, kPrimary)),
                      const SizedBox(width: 12),
                      Expanded(child: _statCard('Appts', '${appointments.length}', Icons.event_outlined, kAccent)),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // ── Motivation ────────────────────
                  _motivationCard(),

                  const SizedBox(height: 24),

                  // ── Upcoming appointments ─────────
                  if (appointments.isNotEmpty) ...[
                    _sectionLabel('Upcoming Appointments'),
                    const SizedBox(height: 10),
                    ...appointments.map((appt) => _appointmentCard(appt)),
                    const SizedBox(height: 20),
                  ],

                  // ── Reminders ─────────────────────
                  _sectionLabel('Today\'s Reminders'),
                  const SizedBox(height: 10),
                  if (medicines.isEmpty)
                    _emptyState('No medicine reminders today.', Icons.medication_outlined)
                  else
                    ...List.generate(medicines.length, (i) => _medicineCard(i)),

                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── UI helpers ───────────────────────────────

  int get _maxStreak => medicines.isEmpty
      ? 0
      : medicines.map((m) => (m['streak'] as int? ?? 0)).reduce((a, b) => a > b ? a : b);

  Widget _sectionLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: const TextStyle(
        fontSize: 14,        // increased from 11
        fontWeight: FontWeight.w700,
        color: kTextHint,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _bookAppointmentCard() {
    return Container(
      decoration: BoxDecoration(
        gradient: kCardGradient,
        borderRadius: BorderRadius.circular(kRadiusMD),
        boxShadow: kElevatedShadow,
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 52, height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(kRadiusSM),
            ),
            child: const Icon(Icons.calendar_today_outlined, color: Colors.white, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Book Appointment',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 18), // increased from 16
                ),
                const SizedBox(height: 2),
                Text(
                  'Schedule a visit with your doctor',
                  style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 13), // increased from 12
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _openBooking,
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(kRadiusSM),
              ),
              child: const Icon(Icons.arrow_forward, color: kPrimary, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _healthTipCard() {
    return Container(
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(kRadiusMD),
        boxShadow: kCardShadow,
        border: Border.all(color: kBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFE3F2FD),
              borderRadius: BorderRadius.circular(kRadiusXS),
            ),
            child: const Icon(Icons.lightbulb_outline, color: kPrimaryLight, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              todayTip ?? '',
              style: const TextStyle(color: kTextPrimary, fontSize: 16, height: 1.4), // increased from 14
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: kTextHint, size: 20),
            onPressed: () => setState(() => todayTip = (List.from(healthTips)..shuffle()).first),
            tooltip: 'New tip',
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(kRadiusMD),
        boxShadow: kCardShadow,
        border: Border.all(color: kBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(kRadiusXS),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(height: 10),
          Text(value, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: kTextSecondary, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _motivationCard() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFEEF5FF),
        borderRadius: BorderRadius.circular(kRadiusMD),
        border: Border.all(color: kBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Text('"', style: TextStyle(fontSize: 48, color: kPrimaryLight, height: 0.9)),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'The greatest wealth is health.',
              style: TextStyle(
                color: kTextPrimary,
                fontSize: 15,
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _appointmentCard(Map<String, dynamic> appt) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(kRadiusMD),
        boxShadow: kCardShadow,
        border: Border.all(color: kBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: kPrimaryPale,
              borderRadius: BorderRadius.circular(kRadiusXS),
            ),
            child: const Icon(Icons.event_available_outlined, color: kPrimary, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dr. ${appt['doctor_first_name'] ?? ''} ${appt['doctor_last_name'] ?? ''}'.trim(),
                  style: const TextStyle(fontWeight: FontWeight.w700, color: kTextPrimary, fontSize: 15),
                ),
                const SizedBox(height: 3),
                Text(
                  appt['reason'] ?? '',
                  style: const TextStyle(color: kTextSecondary, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                appt['appointment_date'] ?? '',
                style: const TextStyle(color: kTextPrimary, fontWeight: FontWeight.w600, fontSize: 13),
              ),
              Text(
                appt['appointment_time'] ?? '',
                style: const TextStyle(color: kPrimaryLight, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _medicineCard(int index) {
    final med = medicines[index];
    final consumed = med['consumed'] as bool? ?? false;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(kRadiusMD),
        boxShadow: kCardShadow,
        border: Border.all(
          color: consumed ? kSuccess.withOpacity(0.3) : kBorder,
        ),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(
              color: consumed ? kSuccess.withOpacity(0.1) : kPrimaryPale,
              borderRadius: BorderRadius.circular(kRadiusXS),
            ),
            child: Icon(
              Icons.medication_outlined,
              color: consumed ? kSuccess : kPrimary,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  med['name']?.toString() ?? '',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: kTextPrimary, fontSize: 15),
                ),
                const SizedBox(height: 3),
                Text(
                  '${med['time']}  •  Streak: ${med['streak']} days',
                  style: const TextStyle(color: kTextSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
          consumed
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: kSuccess.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle, color: kSuccess, size: 16),
                      SizedBox(width: 4),
                      Text('Done', style: TextStyle(color: kSuccess, fontWeight: FontWeight.w600, fontSize: 13)),
                    ],
                  ),
                )
              : ElevatedButton(
                  onPressed: () => markConsumed(index),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kPrimary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(90, 36),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    elevation: 0,
                    textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('Take'),
                ),
        ],
      ),
    );
  }

  Widget _emptyState(String message, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 24),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(kRadiusMD),
        border: Border.all(color: kBorder),
      ),
      child: Column(
        children: [
          Icon(icon, color: kTextHint, size: 36),
          const SizedBox(height: 8),
          Text(message, style: const TextStyle(color: kTextSecondary, fontSize: 14)),
        ],
      ),
    );
  }
}
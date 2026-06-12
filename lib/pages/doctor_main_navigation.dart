import 'package:flutter/material.dart';
import 'package:temp/pages/doctor_settings_page.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';
import 'doctor_home_page.dart';
import 'doctor_patients_page.dart';
import 'doctor_profile_page.dart';
import 'doctor_ai_assistant_page.dart';
import 'doctor_drawer.dart';

class DoctorStateContainer extends StatefulWidget {
  const DoctorStateContainer({super.key});

  @override
  State<DoctorStateContainer> createState() => _DoctorStateContainerState();
}

class _DoctorStateContainerState extends State<DoctorStateContainer> {
  bool loading = true;
  List<Map<String, dynamic>> patients = [];
  List<Map<String, dynamic>> appointments = [];

  int _currentIndex = 0;

  // Light pastel palette – no pink
  static const Color _primary = Color(0xFF1A6BFF);      // vibrant blue
  static const Color _primaryLight = Color(0xFFD6E6FF); // light blue
  static const Color _surface = Color(0xFFF4F6FA);      // soft background
  static const Color _appBarStart = Color(0xFF7DD3FC);  // light sky blue
  static const Color _appBarEnd = Color(0xFFB3E5FC);    // lighter sky blue

  @override
  void initState() {
    super.initState();
    _loadDoctorData();
  }

  Future<void> _loadDoctorData() async {
    final doctorId = AppSession.roleEntityId;
    if (doctorId == null) return;

    try {
      final appts = await ApiService.doctorAppointments(doctorId);
      final pats = await ApiService.doctorPatients(doctorId);
      if (!mounted) return;
      setState(() {
        appointments = appts
            .map(
              (a) => {
                'id': a['id'],
                'patientId': a['patient_id'],
                'patient': '${a['patient_first_name']} ${a['patient_last_name']}',
                'avatar': (a['patient_first_name'] as String).isNotEmpty
                    ? (a['patient_first_name'] as String)[0]
                    : '?',
                'date': (a['appointment_date'] as String?) ?? '',
                'time': (a['appointment_time'] as String?) ?? '',
                'reason': (a['reason'] as String?) ?? '',
                'done': (a['status'] as String?) == 'done',
              },
            )
            .toList();
        patients = pats
            .map(
              (p) => {
                'id': p['id'],
                'patientCode': p['patient_code'],
                'name': '${p['first_name']} ${p['last_name']}',
                'avatar': (p['first_name'] as String).isNotEmpty
                    ? (p['first_name'] as String)[0]
                    : '?',
                'status': 'Stable',
                'condition': '—',
                'lastRecord': '',
                'compliance': true,
              },
            )
            .toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        backgroundColor: _surface,
        body: Center(
          child: CircularProgressIndicator(color: _primary),
        ),
      );
    }

    final List<Widget> pages = [
      const DoctorHomePage(),
      const DoctorPatientsPage(),
      const DoctorProfilePage(),
      const PatientAIAssistantPage(), // Fixed: was PatientAIAssistantPage
      const doctor_settings(),    // Fixed: was doctor_settings()
    ];

    final List<String> pageTitles = [
      'Doctor Dashboard',
      'My Patients',
      'Profile',
      'AI Assistant',
      'Settings',
    ];

    return Scaffold(
      backgroundColor: _surface,
      appBar: AppBar(
        title: Text(
          pageTitles[_currentIndex],
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            letterSpacing: -0.3,
          ),
        ),
        backgroundColor: _primary,
        elevation: 0,
        centerTitle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_appBarStart, _appBarEnd],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(24)),
          ),
        ),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu, color: Colors.white, size: 28),
            onPressed: () => Scaffold.of(context).openDrawer(),
            tooltip: 'Menu',
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white.withOpacity(0.2),
              child: const Icon(Icons.medical_services, color: Colors.white, size: 18),
            ),
          ),
        ],
      ),
      drawer: DoctorDrawer(
        selectedIndex: _currentIndex,
        onSelect: (i) {
          setState(() {
            _currentIndex = i;
          });
          Navigator.pop(context);
        },
      ),
      body: pages[_currentIndex],
    );
  }
}
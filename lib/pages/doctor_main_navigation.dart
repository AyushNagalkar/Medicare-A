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
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final List<Widget> pages = [
      DoctorHomePage(
        patients: patients,
        appointments: appointments,
        addAppointment: (_) {},
        markAppointmentDone: (_) {},
        deleteAppointment: (_) {},
      ),
      DoctorPatientsPage(patients: patients, addPatient: (_) {}),
      const DoctorProfilePage(),
      const PatientAIAssistantPage(),
      const doctor_settings(),
    ];
    final List<String> pageTitles = [
      'Doctor Dashboard',
      'My Patients',
      'Doctor Profile',
      'AI Health Assistant',
    ];
    return Scaffold(
      appBar: AppBar(title: Text(pageTitles[_currentIndex])),
      drawer: DoctorDrawer(
        selectedIndex: _currentIndex,
        onSelect: (i) {
          setState(() {
            _currentIndex = i;
            print(i);
          });
          Navigator.pop(context);
        },
      ),
      body: pages[_currentIndex],
    );
  }
}

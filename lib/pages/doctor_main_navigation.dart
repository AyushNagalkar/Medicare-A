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
  List<Map<String, dynamic>> patients = [
    {
      'id': 'p1',
      'name': 'Alex Johnson',
      'avatar': 'A',
      'condition': 'Hypertension',
      'status': 'Stable',
      'lastRecord': 'BP: 130/85, Lisinopril 10mg',
      'compliance': true,
      'records': [
        {
          'disease': 'Hypertension',
          'diagnosisDate': '2023-11-15',
          'medicine': 'Lisinopril 10mg',
          'duration': '6 months',
          'hospital': 'City Hospital',
          'doctor': 'Dr. Sarah Miller',
          'notes': 'Monitor BP daily',
          'precautions': 'Reduce salt intake',
          'avoid': 'Salty foods',
        },
      ],
    },
    {
      'id': 'p2',
      'name': 'Maria Garcia',
      'avatar': 'M',
      'condition': 'Type 2 Diabetes',
      'status': 'Needs Attention',
      'lastRecord': 'Glucose: 180 mg/dL, Metformin 500mg',
      'compliance': false,
      'records': [
        {
          'disease': 'Type 2 Diabetes',
          'diagnosisDate': '2023-09-22',
          'medicine': 'Metformin 500mg',
          'duration': 'Ongoing',
          'hospital': 'Metro Clinic',
          'doctor': 'Dr. James Wilson',
          'notes': 'Check blood sugar before breakfast',
          'precautions': 'Exercise regularly',
          'avoid': 'Sugary foods',
        },
      ],
    },
  ];

  List<Map<String, dynamic>> appointments = [
    {
      'patient': 'Alex Johnson',
      'avatar': 'A',
      'date': '2024-06-10',
      'time': '10:00 AM',
      'reason': 'Follow-up for Hypertension',
      'done': false,
    },
    {
      'patient': 'Maria Garcia',
      'avatar': 'M',
      'date': '2024-06-10',
      'time': '11:30 AM',
      'reason': 'New Consultation - Diabetes',
      'done': false,
    },
  ];

  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadDoctorDashboard();
  }

  Future<void> _loadDoctorDashboard() async {
    final doctorId = AppSession.roleEntityId;
    if (doctorId == null) return;

    try {
      final response = await ApiService.getDoctorDashboard(doctorId);
      final apptRows =
          (response['appointments'] as List<dynamic>? ?? [])
              .cast<Map<String, dynamic>>();

      if (!mounted || apptRows.isEmpty) return;
      setState(() {
        appointments = apptRows
            .map(
              (a) => {
                'id': a['id'],
                'patient': '${a['first_name']} ${a['last_name']}',
                'avatar': (a['first_name'] as String).isNotEmpty
                    ? (a['first_name'] as String)[0]
                    : '?',
                'date': (a['appointment_date'] as String?) ?? '',
                'time': (a['appointment_time'] as String?) ?? '',
                'reason': (a['reason'] as String?) ?? '',
                'done': (a['status'] as String?) == 'done',
              },
            )
            .toList();
      });
    } catch (_) {
      // Keep local mock data if API is not ready.
    }
  }

  void addPatient(Map<String, dynamic> patient) {
    setState(() {
      patients.add(patient);
    });
  }

  void addAppointment(Map<String, dynamic> appt) {
    setState(() {
      appointments.add(appt);
    });
  }

  void markAppointmentDone(int index) {
    setState(() {
      appointments[index]['done'] = true;
    });
  }

  void deleteAppointment(int index) {
    setState(() {
      appointments.removeAt(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> _pages = [
      DoctorHomePage(
        patients: patients,
        appointments: appointments,
        addAppointment: addAppointment,
        markAppointmentDone: markAppointmentDone,
        deleteAppointment: deleteAppointment,
      ),
      DoctorPatientsPage(patients: patients, addPatient: addPatient),
      const DoctorProfilePage(),
      const PatientAIAssistantPage(),
      const doctor_settings(),
    ];
    final List<String> _pageTitles = [
      'Doctor Dashboard',
      'My Patients',
      'Doctor Profile',
      'AI Health Assistant',
    ];
    return Scaffold(
      appBar: AppBar(title: Text(_pageTitles[_currentIndex])),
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
      body: _pages[_currentIndex],
    );
  }
}

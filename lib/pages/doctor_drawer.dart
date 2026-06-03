import 'package:flutter/material.dart';
import 'package:temp/pages/login.dart';
import 'package:temp/services/app_session.dart';
import 'package:temp/services/api_service.dart';

class DoctorDrawer extends StatefulWidget {
  final int selectedIndex;
  final Function(int) onSelect;
  const DoctorDrawer({super.key, required this.selectedIndex, required this.onSelect});

  @override
  State<DoctorDrawer> createState() => _DoctorDrawerState();
}

class _DoctorDrawerState extends State<DoctorDrawer> {
  String _doctorName = 'Doctor';
  String _specialization = 'General Medicine';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadDoctorInfo();
  }

  Future<void> _loadDoctorInfo() async {
    final user = AppSession.user;
    final doctorId = AppSession.roleEntityId;
    if (user != null) {
      setState(() {
        _doctorName = 'Dr. ${user.firstName ?? ''} ${user.lastName ?? ''}'.trim();
        if (_doctorName == 'Dr. ') _doctorName = 'Doctor';
      });
    }
    if (doctorId != null) {
      try {
        final profile = await ApiService.getDoctorProfile(doctorId);
        if (mounted && profile['specialization'] != null) {
          setState(() => _specialization = profile['specialization']);
        }
      } catch (e) {
        // keep default
      }
    }
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Theme.of(context).colorScheme.primary, Theme.of(context).colorScheme.primaryContainer],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, size: 40, color: Colors.blue),
                ),
                const SizedBox(height: 12),
                Text(
                  _loading ? 'Loading...' : _doctorName,
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  _loading ? '' : _specialization,
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ],
            ),
          ),
          _buildDrawerItem(0, Icons.dashboard, 'Dashboard', widget.selectedIndex == 0),
          _buildDrawerItem(1, Icons.people, 'Patients', widget.selectedIndex == 1),
          _buildDrawerItem(2, Icons.person, 'Profile', widget.selectedIndex == 2),
          _buildDrawerItem(3, Icons.assistant, 'AI Assistant', widget.selectedIndex == 3),
          const Divider(),
          _buildDrawerItem(4, Icons.settings, 'Settings', widget.selectedIndex == 4),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.red),
            title: const Text('Logout', style: TextStyle(color: Colors.red)),
            onTap: () {
              AppSession.clear();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const login()),
                (route) => false,
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem(int index, IconData icon, String title, bool selected) {
    return ListTile(
      leading: Icon(icon, color: selected ? Theme.of(context).colorScheme.primary : null),
      title: Text(title, style: TextStyle(color: selected ? Theme.of(context).colorScheme.primary : null)),
      selected: selected,
      onTap: () => widget.onSelect(index),
    );
  }
}
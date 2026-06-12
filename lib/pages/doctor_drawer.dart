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

  // Light pastel palette – no pink
  static const Color _primary = Color(0xFF1A6BFF);        // vibrant blue
  static const Color _primaryLight = Color(0xFFD6E6FF);    // light blue
  static const Color _headerBg = Color(0xFFE0F2FE);        // very light sky blue
  static const Color _surface = Color(0xFFFFFFFF);
  static const Color _textPrimary = Color(0xFF1E293B);
  static const Color _textSecondary = Color(0xFF64748B);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _danger = Color(0xFFEF4444);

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
      child: Container(
        color: _surface,
        child: Column(
          children: [
            // Modern header with light gradient
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 48, bottom: 24, left: 20, right: 20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF7DD3FC), Color(0xFFB3E5FC)], // light sky blues
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(28),
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const CircleAvatar(
                          radius: 32,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.person, size: 36, color: Color(0xFF1A6BFF)),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _loading ? 'Loading...' : _doctorName,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1E293B),
                                letterSpacing: -0.2,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _loading ? '' : _specialization,
                              style: const TextStyle(
                                fontSize: 14,
                                color: Color(0xFF475569),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.verified, size: 14, color: Color(0xFF1A6BFF)),
                        SizedBox(width: 6),
                        Text(
                          'Verified Doctor',
                          style: TextStyle(color: Color(0xFF1A6BFF), fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Menu items
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _buildDrawerTile(0, Icons.dashboard_outlined, Icons.dashboard, 'Dashboard'),
                  _buildDrawerTile(1, Icons.people_outline, Icons.people, 'Patients'),
                  _buildDrawerTile(2, Icons.person_outline, Icons.person, 'Profile'),
                  _buildDrawerTile(3, Icons.assistant_outlined, Icons.assistant, 'AI Assistant'),
                  const Divider(height: 32, thickness: 1, indent: 12, endIndent: 12),
                  _buildDrawerTile(4, Icons.settings_outlined, Icons.settings, 'Settings'),
                  _buildLogoutTile(),
                ],
              ),
            ),
            // Footer
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(
                'MediCare v1.0',
                style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerTile(int index, IconData icon, IconData activeIcon, String label) {
    final isSelected = widget.selectedIndex == index;
    final color = isSelected ? _primary : _textSecondary;
    final bgColor = isSelected ? _primaryLight : Colors.transparent;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => widget.onSelect(index),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  isSelected ? activeIcon : icon,
                  color: color,
                  size: 24,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      color: color,
                    ),
                  ),
                ),
                if (isSelected)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: _primary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLogoutTile() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4, top: 8),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            AppSession.clear();
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const login()),
              (route) => false,
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: const Row(
              children: [
                Icon(Icons.logout_outlined, color: _danger, size: 24),
                SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Logout',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.normal, color: _danger),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:temp/pages/login.dart';
import 'package:temp/services/app_session.dart';

class PatientDrawer extends StatefulWidget {
  final int selectedIndex;
  final Function(int) onSelect;
  const PatientDrawer({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
  });

  @override
  State<PatientDrawer> createState() => _PatientDrawerState();
}

class _PatientDrawerState extends State<PatientDrawer> {
  String userName = "Loading";

  @override
  void initState() {
    super.initState();
    _fetchUserName();
  }

  void _fetchUserName() {
    setState(() {
      userName = AppSession.user?.firstName ?? 'Patient';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
        ),
        child: Column(
          children: [
            // Custom header with gradient and user info
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(top: 48, bottom: 24, left: 20, right: 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.teal.shade700, Colors.teal.shade300],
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
                              color: Colors.black.withOpacity(0.1),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const CircleAvatar(
                          radius: 32,
                          backgroundColor: Colors.white,
                          child: Icon(Icons.person, size: 36, color: Colors.teal),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userName,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                                letterSpacing: -0.2,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Patient',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.white70,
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
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.health_and_safety, size: 16, color: Colors.white),
                        SizedBox(width: 6),
                        Text(
                          'Health Record Active',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Menu items list
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [
                  _buildDrawerTile(
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home,
                    label: 'Home',
                    index: 0,
                  ),
                  _buildDrawerTile(
                    icon: Icons.family_restroom_outlined,
                    activeIcon: Icons.family_restroom,
                    label: 'Family Connect',
                    index: 1,
                  ),
                  _buildDrawerTile(
                    icon: Icons.person_outline,
                    activeIcon: Icons.person,
                    label: 'Profile',
                    index: 2,
                  ),
                  _buildDrawerTile(
                    icon: Icons.psychology_outlined,
                    activeIcon: Icons.psychology,
                    label: 'AI Assistant',
                    index: 3,
                  ),
                  _buildDrawerTile(
                    icon: Icons.medication_outlined,
                    activeIcon: Icons.medication,
                    label: 'Reminders',
                    index: 4,
                  ),
                  const Divider(height: 32, thickness: 1, indent: 12, endIndent: 12),
                  _buildDrawerTile(
                    icon: Icons.settings_outlined,
                    activeIcon: Icons.settings,
                    label: 'Settings',
                    index: 5,
                  ),
                  _buildDrawerTile(
                    icon: Icons.logout_outlined,
                    activeIcon: Icons.logout,
                    label: 'Logout',
                    isLogout: true,
                    onTap: () async {
                      AppSession.clear();
                      if (mounted) {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (context) => const login()),
                          (route) => false,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            // Footer (optional)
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

  Widget _buildDrawerTile({
    required IconData icon,
    required IconData activeIcon,
    required String label,
    int? index,
    bool isLogout = false,
    VoidCallback? onTap,
  }) {
    final isSelected = !isLogout && widget.selectedIndex == index;
    final color = isLogout ? Colors.redAccent : (isSelected ? Colors.teal : Colors.grey.shade700);
    final bgColor = isSelected ? Colors.teal.shade50 : Colors.transparent;

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap ?? (isLogout ? null : () => widget.onSelect(index!)),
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
                      color: Colors.teal,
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
}
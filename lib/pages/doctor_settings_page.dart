import 'package:flutter/material.dart';

class doctor_settings extends StatefulWidget {
  const doctor_settings({super.key});

  @override
  State<doctor_settings> createState() => doctor_settingsState();
}

class doctor_settingsState extends State<doctor_settings> {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.blue.withOpacity(0.06),
      padding: const EdgeInsets.all(16),
      child: const Center(
        child: Text(
          'Doctor Settings (UI only)',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}

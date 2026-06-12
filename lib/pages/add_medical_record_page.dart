import 'package:flutter/material.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';

class AddMedicalRecordPage extends StatefulWidget {
  final String? patientId;

  const AddMedicalRecordPage({super.key, this.patientId});

  @override
  State<AddMedicalRecordPage> createState() => _AddMedicalRecordPageState();
}

class _AddMedicalRecordPageState extends State<AddMedicalRecordPage>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final _diseaseController = TextEditingController();
  final _diagnosisDateController = TextEditingController();
  final _medicineController = TextEditingController();
  final _durationController = TextEditingController();
  final _hospitalController = TextEditingController();
  final _doctorNameController = TextEditingController();
  final _notesController = TextEditingController();
  final _precautionsController = TextEditingController();
  final _avoidController = TextEditingController();

  bool _addReminder = false;
  String _reminderTime = '08:00 AM';
  bool _notifyFamily = false;
  bool _isSaving = false;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  // Design system (same colors)
  static const Color _bg = Color(0xFFF4F6FA);
  static const Color _surface = Color(0xFFFFFFFF);
  static const Color _surfaceAlt = Color(0xFFF8FAFD);
  static const Color _primary = Color(0xFF1A6BFF);
  static const Color _primaryLight = Color(0xFFEAF0FF);
  static const Color _teal = Color(0xFF0ABFBC);
  static const Color _tealLight = Color(0xFFE6FAFA);
  static const Color _amber = Color(0xFFF59E0B);
  static const Color _amberLight = Color(0xFFFFF8E6);
  static const Color _red = Color(0xFFEF4444);
  static const Color _redLight = Color(0xFFFEF2F2);
  static const Color _success = Color(0xFF10B981);
  static const Color _successLight = Color(0xFFECFDF5);
  static const Color _textPrimary = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);
  static const Color _textMuted = Color(0xFF94A3B8);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _divider = Color(0xFFF1F5F9);

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeOut,
    );
    _fadeController.forward();
    _prefillDoctorName();
  }

  Future<void> _prefillDoctorName() async {
    final user = AppSession.user;
    if (user != null && user.firstName != null && user.lastName != null) {
      _doctorNameController.text = 'Dr. ${user.firstName} ${user.lastName}';
    } else {
      final doctorId = AppSession.roleEntityId;
      if (doctorId != null) {
        try {
          final profile = await ApiService.getDoctorProfile(doctorId);
          if (mounted && profile['first_name'] != null) {
            _doctorNameController.text =
                'Dr. ${profile['first_name']} ${profile['last_name']}';
          }
        } catch (_) {}
      }
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _primary,
            onPrimary: Colors.white,
            surface: _surface,
            onSurface: _textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      _diagnosisDateController.text = picked.toIso8601String().split('T').first;
    }
  }

  Future<void> _selectReminderTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _primary,
            onPrimary: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() {
        _reminderTime = picked.format(context);
      });
    }
  }

  Future<void> _saveRecord() async {
    if (!_formKey.currentState!.validate()) return;
    final patientId = widget.patientId;
    if (patientId == null) {
      _showSnack('Patient context missing.', isError: true);
      return;
    }

    setState(() => _isSaving = true);
    try {
      await ApiService.addMedicalRecord(
        patientId: patientId,
        doctorId: AppSession.roleEntityId,
        disease: _diseaseController.text.trim(),
        diagnosisDate: _diagnosisDateController.text.trim(),
        medicine: _medicineController.text.trim(),
        duration: _durationController.text.trim(),
        hospital: _hospitalController.text.trim(),
        doctorName: _doctorNameController.text.trim(),
        notes: _notesController.text.trim(),
        precautions: _precautionsController.text.trim(),
        avoid: _avoidController.text.trim(),
      );

      if (_addReminder && _medicineController.text.trim().isNotEmpty) {
        await ApiService.addReminder(
          patientId: patientId,
          medicineName: _medicineController.text.trim(),
          reminderTime: _reminderTime,
        );
      }

      if (!mounted) return;
      _showSnack('Medical record saved successfully.', isError: false);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _showSnack(e.toString().replaceFirst('Exception: ', ''), isError: true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSnack(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
                child: Text(
              message,
              style: const TextStyle(fontSize: 15), // bigger snack text
            )),
          ],
        ),
        backgroundColor: isError ? _red : _success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
            children: [
              _buildPatientBanner(),
              const SizedBox(height: 24),
              _buildSectionHeader('Clinical Information', Icons.medical_information_outlined),
              const SizedBox(height: 12),
              _buildCard(children: [
                _buildField(
                  controller: _diseaseController,
                  label: 'Disease / Condition',
                  hint: 'e.g. Type 2 Diabetes',
                  icon: Icons.coronavirus_outlined,
                  accentColor: _red,
                  accentLight: _redLight,
                  required: true,
                ),
                _buildDivider(),
                _buildDateField(),
                _buildDivider(),
                _buildField(
                  controller: _hospitalController,
                  label: 'Hospital / Clinic',
                  hint: 'e.g. City Medical Center',
                  icon: Icons.business_outlined,
                  accentColor: _primary,
                  accentLight: _primaryLight,
                ),
                _buildDivider(),
                _buildField(
                  controller: _doctorNameController,
                  label: "Attending Physician",
                  hint: 'Dr. Full Name',
                  icon: Icons.person_outline,
                  accentColor: _primary,
                  accentLight: _primaryLight,
                ),
              ]),
              const SizedBox(height: 24),
              _buildSectionHeader('Treatment Plan', Icons.medical_services_outlined),
              const SizedBox(height: 12),
              _buildCard(children: [
                _buildField(
                  controller: _medicineController,
                  label: 'Prescribed Medicine',
                  hint: 'e.g. Metformin 500mg',
                  icon: Icons.medication_outlined,
                  accentColor: _teal,
                  accentLight: _tealLight,
                  required: true,
                ),
                _buildDivider(),
                _buildField(
                  controller: _durationController,
                  label: 'Treatment Duration',
                  hint: 'e.g. 3 months',
                  icon: Icons.schedule_outlined,
                  accentColor: _teal,
                  accentLight: _tealLight,
                ),
                _buildDivider(),
                _buildField(
                  controller: _precautionsController,
                  label: 'Precautions',
                  hint: 'Special care instructions...',
                  icon: Icons.shield_outlined,
                  accentColor: _amber,
                  accentLight: _amberLight,
                  maxLines: 2,
                ),
                _buildDivider(),
                _buildField(
                  controller: _avoidController,
                  label: 'Foods / Activities to Avoid',
                  hint: 'e.g. Alcohol, strenuous exercise',
                  icon: Icons.do_not_disturb_alt_outlined,
                  accentColor: _amber,
                  accentLight: _amberLight,
                  maxLines: 2,
                ),
                _buildDivider(),
                _buildField(
                  controller: _notesController,
                  label: 'Clinical Notes',
                  hint: 'Additional observations or instructions...',
                  icon: Icons.notes_outlined,
                  accentColor: _primary,
                  accentLight: _primaryLight,
                  maxLines: 3,
                ),
              ]),
              const SizedBox(height: 24),
              _buildSectionHeader('Notifications & Reminders', Icons.notifications_outlined),
              const SizedBox(height: 12),
              _buildCard(children: [
                _buildToggleRow(
                  title: 'Medicine Reminder',
                  subtitle: 'Notify patient to take prescribed medicine',
                  icon: Icons.alarm_outlined,
                  iconColor: _teal,
                  iconBg: _tealLight,
                  value: _addReminder,
                  onChanged: (val) => setState(() => _addReminder = val),
                ),
                if (_addReminder) ...[
                  _buildDivider(),
                  _buildTimePickerRow(),
                ],
                _buildDivider(),
                _buildToggleRow(
                  title: 'Notify Family Members',
                  subtitle: 'Share diagnosis summary with linked family',
                  icon: Icons.group_outlined,
                  iconColor: _primary,
                  iconBg: _primaryLight,
                  value: _notifyFamily,
                  onChanged: (val) => setState(() => _notifyFamily = val),
                ),
              ]),
              const SizedBox(height: 32),
              _buildSaveButton(),
            ],
          ),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _surface,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: _border,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
        color: _textPrimary,
        onPressed: () => Navigator.pop(context),
      ),
      title: Column(
        children: [
          const Text(
            'New Medical Record',
            style: TextStyle(
              color: _textPrimary,
              fontSize: 18, // increased from 16
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          Text(
            'Patient Record',
            style: TextStyle(
              color: _textMuted,
              fontSize: 12, // increased from 11
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
      centerTitle: true,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _primaryLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              children: [
                Icon(Icons.drafts_outlined, size: 14, color: _primary),
                SizedBox(width: 4),
                Text('Draft', style: TextStyle(fontSize: 12, color: _primary, fontWeight: FontWeight.w600)), // increased from 12
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPatientBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A6BFF), Color(0xFF0ABFBC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _primary.withOpacity(0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(Icons.health_and_safety_outlined, color: Colors.white, size: 28), // increased from 26
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Creating Medical Record',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16, // increased from 15
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'All fields marked * are required',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.75),
                    fontSize: 13, // increased from 12
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _diagnosisDateController.text.isEmpty
                  ? 'Today'
                  : _diagnosisDateController.text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12, // increased from 11
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _textSecondary), // increased from 16
        const SizedBox(width: 7),
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 13, // increased from 11
            fontWeight: FontWeight.w700,
            color: _textSecondary,
            letterSpacing: 1.0,
          ),
        ),
      ],
    );
  }

  Widget _buildCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildDivider() {
    return const Divider(height: 1, thickness: 1, color: _divider, indent: 20, endIndent: 20);
  }

  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    required Color accentColor,
    required Color accentLight,
    bool required = false,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        style: const TextStyle(
          fontSize: 16, // increased from 14
          color: _textPrimary,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: required ? '$label *' : label,
          labelStyle: const TextStyle(
            fontSize: 15, // increased from 13
            color: _textMuted,
            fontWeight: FontWeight.w400,
          ),
          hintText: hint,
          hintStyle: const TextStyle(fontSize: 14, color: _textMuted), // increased from 13
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 4, right: 0),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              padding: const EdgeInsets.all(8), // increased padding for bigger icon area
              decoration: BoxDecoration(
                color: accentLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: accentColor), // increased from 16
            ),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          errorStyle: const TextStyle(fontSize: 12, color: _red), // increased from 11
        ),
        validator: required ? (v) => (v == null || v.isEmpty) ? 'This field is required' : null : null,
      ),
    );
  }

  Widget _buildDateField() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: TextFormField(
        controller: _diagnosisDateController,
        readOnly: true,
        onTap: _selectDate,
        style: const TextStyle(
          fontSize: 16, // increased from 14
          color: _textPrimary,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          labelText: 'Date of Diagnosis *',
          labelStyle: const TextStyle(fontSize: 15, color: _textMuted), // increased from 13
          hintText: 'Select date',
          hintStyle: const TextStyle(fontSize: 14, color: _textMuted), // increased from 13
          prefixIcon: Padding(
            padding: const EdgeInsets.only(left: 4, right: 0),
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: _primaryLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.calendar_today_outlined, size: 18, color: _primary), // increased from 16
            ),
          ),
          suffixIcon: const Icon(Icons.chevron_right_rounded, color: _textMuted),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          errorStyle: const TextStyle(fontSize: 12, color: _red), // increased from 11
        ),
        validator: (v) => (v == null || v.isEmpty) ? 'Please select a date' : null,
      ),
    );
  }

  Widget _buildToggleRow({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10), // increased padding
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: iconColor), // increased from 18
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16, // increased from 14
                    fontWeight: FontWeight.w600,
                    color: _textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 13, // increased from 12
                    color: _textSecondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: _primary,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  Widget _buildTimePickerRow() {
    return InkWell(
      onTap: _selectReminderTime,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _tealLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.access_time_rounded, size: 20, color: _teal), // increased from 18
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Reminder Time',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _textPrimary), // increased from 14
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Tap to change time',
                    style: TextStyle(fontSize: 13, color: _textSecondary), // increased from 12
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), // larger padding
              decoration: BoxDecoration(
                color: _tealLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _reminderTime,
                style: const TextStyle(
                  fontSize: 14, // increased from 13
                  fontWeight: FontWeight.w700,
                  color: _teal,
                ),
              ),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right_rounded, color: _textMuted, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSaveButton() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isSaving ? null : _saveRecord,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              disabledBackgroundColor: _primary.withOpacity(0.6),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            child: _isSaving
                ? const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Saving Record...',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.2), // increased from 15
                      ),
                    ],
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle_outline_rounded, size: 22), // increased from 20
                      SizedBox(width: 10),
                      Text(
                        'Save Medical Record',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, letterSpacing: 0.2), // increased from 15
                      ),
                    ],
                  ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text(
            'Cancel',
            style: TextStyle(fontSize: 15, color: _textSecondary, fontWeight: FontWeight.w500), // increased from 14
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _diseaseController.dispose();
    _diagnosisDateController.dispose();
    _medicineController.dispose();
    _durationController.dispose();
    _hospitalController.dispose();
    _doctorNameController.dispose();
    _notesController.dispose();
    _precautionsController.dispose();
    _avoidController.dispose();
    super.dispose();
  }
}
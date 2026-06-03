import 'package:flutter/material.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';

class DoctorProfilePage extends StatefulWidget {
  const DoctorProfilePage({super.key});

  @override
  State<DoctorProfilePage> createState() => _DoctorProfilePageState();
}

class _DoctorProfilePageState extends State<DoctorProfilePage> {
  bool _loading = true;
  Map<String, dynamic> _profile = {};

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final doctorId = AppSession.roleEntityId;
    if (doctorId == null) return;
    try {
      final data = await ApiService.getDoctorProfile(doctorId);
      if (mounted) {
        setState(() {
          _profile = data;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _editProfile() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (ctx) => EditDoctorProfilePage(profile: _profile)),
    );
    if (result == true) await _loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    final name = '${_profile['first_name'] ?? ''} ${_profile['last_name'] ?? ''}'.trim();
    final email = _profile['email'] ?? '';
    final specialization = _profile['specialization'] ?? 'General Medicine';
    final experience = _profile['experience_years'] ?? 0;
    final bio = _profile['bio'] ?? 'No bio provided.';
    final achievements = _profile['achievements'] ?? '';

    final specialtiesData = _profile['specialties'];
    final List<String> specialties = (specialtiesData is String && specialtiesData.isNotEmpty)
        ? specialtiesData.split(',').map((String s) => s.trim()).where((String s) => s.isNotEmpty).toList()
        : [];

    final clinicAddress = _profile['clinic_address'] ?? 'Not specified';
    final phone = _profile['phone'] ?? 'Not provided';
    final feeRaw = _profile['consultation_fee'];
    final fee = double.tryParse(feeRaw?.toString() ?? '0.0') ?? 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Doctor Profile'), actions: [
        IconButton(onPressed: _editProfile, icon: const Icon(Icons.edit)),
      ]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                CircleAvatar(
                  radius: 45,
                  backgroundColor: Colors.blue.shade100,
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'D',
                    style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.blue),
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 4),
                      Text(specialization, style: const TextStyle(fontSize: 16, color: Colors.grey)),
                      const SizedBox(height: 4),
                      Row(children: List.generate(5, (_) => const Icon(Icons.star, color: Colors.amber, size: 18))),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Stats card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _statColumn('Experience', '$experience yrs', Icons.work),
                    _statColumn('Patients', '500+', Icons.people),
                    _statColumn('Fee', '₹${fee.toStringAsFixed(0)}', Icons.currency_rupee),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Specialties
            const Text('Specialties', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: specialties.isEmpty
                  ? [const Chip(label: Text('Not specified'))]
                  : specialties.map((s) => Chip(label: Text(s))).toList(),
            ),
            const SizedBox(height: 24),

            // Bio
            const Text('About', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(bio, style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 24),

            // Achievements
            if (achievements.isNotEmpty) ...[
              const Text('Achievements', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text(achievements),
              const SizedBox(height: 24),
            ],

            // Practice Details
            const Text('Practice Details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Card(child: ListTile(leading: const Icon(Icons.location_on), title: const Text('Clinic Address'), subtitle: Text(clinicAddress))),
            Card(child: ListTile(leading: const Icon(Icons.phone), title: const Text('Phone'), subtitle: Text(phone))),
            Card(child: ListTile(leading: const Icon(Icons.email), title: const Text('Email'), subtitle: Text(email))),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _statColumn(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.blue),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }
}

// ===================== BEAUTIFIED EDIT PROFILE PAGE =====================

class EditDoctorProfilePage extends StatefulWidget {
  final Map<String, dynamic> profile;
  const EditDoctorProfilePage({super.key, required this.profile});

  @override
  State<EditDoctorProfilePage> createState() => _EditDoctorProfilePageState();
}

class _EditDoctorProfilePageState extends State<EditDoctorProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _firstNameCtrl;
  late TextEditingController _lastNameCtrl;
  late TextEditingController _emailCtrl;
  late TextEditingController _specializationCtrl;
  late TextEditingController _experienceCtrl;
  late TextEditingController _bioCtrl;
  late TextEditingController _achievementsCtrl;
  late TextEditingController _specialtiesCtrl;
  late TextEditingController _clinicAddressCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _feeCtrl;

  @override
  void initState() {
    super.initState();
    _firstNameCtrl = TextEditingController(text: widget.profile['first_name'] ?? '');
    _lastNameCtrl = TextEditingController(text: widget.profile['last_name'] ?? '');
    _emailCtrl = TextEditingController(text: widget.profile['email'] ?? '');
    _specializationCtrl = TextEditingController(text: widget.profile['specialization'] ?? '');
    _experienceCtrl = TextEditingController(text: (widget.profile['experience_years'] ?? 0).toString());
    _bioCtrl = TextEditingController(text: widget.profile['bio'] ?? '');
    _achievementsCtrl = TextEditingController(text: widget.profile['achievements'] ?? '');
    _specialtiesCtrl = TextEditingController(text: widget.profile['specialties'] ?? '');
    _clinicAddressCtrl = TextEditingController(text: widget.profile['clinic_address'] ?? '');
    _phoneCtrl = TextEditingController(text: widget.profile['phone'] ?? '');
    _feeCtrl = TextEditingController(text: (widget.profile['consultation_fee'] ?? 0.0).toString());
  }

  @override
  void dispose() {
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _specializationCtrl.dispose();
    _experienceCtrl.dispose();
    _bioCtrl.dispose();
    _achievementsCtrl.dispose();
    _specialtiesCtrl.dispose();
    _clinicAddressCtrl.dispose();
    _phoneCtrl.dispose();
    _feeCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Changes'),
        content: const Text('Do you want to save your profile changes?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );
    if (confirm != true) return;

    final doctorId = AppSession.roleEntityId;
    if (doctorId == null) return;

    final updates = {
      'firstName': _firstNameCtrl.text.trim(),
      'lastName': _lastNameCtrl.text.trim(),
      'email': _emailCtrl.text.trim(),
      'specialization': _specializationCtrl.text.trim(),
      'experienceYears': int.tryParse(_experienceCtrl.text.trim()) ?? 0,
      'bio': _bioCtrl.text.trim(),
      'achievements': _achievementsCtrl.text.trim(),
      'specialties': _specialtiesCtrl.text.trim(),
      'clinicAddress': _clinicAddressCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim(),
      'consultationFee': double.tryParse(_feeCtrl.text.trim()) ?? 0.0,
    };

    try {
      await ApiService.updateDoctorProfile(doctorId, updates);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Profile'),
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Save', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildInputCard('First Name', _firstNameCtrl, Icons.person),
            _buildInputCard('Last Name', _lastNameCtrl, Icons.person_outline),
            _buildInputCard('Email', _emailCtrl, Icons.email, keyboardType: TextInputType.emailAddress),
            _buildInputCard('Primary Specialization', _specializationCtrl, Icons.medical_services),
            _buildInputCard('Years of Experience', _experienceCtrl, Icons.work_history, keyboardType: TextInputType.number),
            _buildInputCard('Bio', _bioCtrl, Icons.description, maxLines: 3),
            _buildInputCard('Achievements', _achievementsCtrl, Icons.emoji_events, maxLines: 3),
            _buildInputCard('Specialties (comma separated)', _specialtiesCtrl, Icons.label, helperText: 'e.g., Cardiology, Hypertension'),
            _buildInputCard('Clinic Address', _clinicAddressCtrl, Icons.location_on, maxLines: 2),
            _buildInputCard('Phone Number', _phoneCtrl, Icons.phone, keyboardType: TextInputType.phone),
            _buildInputCard('Consultation Fee (₹)', _feeCtrl, Icons.currency_rupee, keyboardType: TextInputType.number),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('Save Profile'),
                style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildInputCard(String label, TextEditingController controller, IconData icon,
      {bool required = false, int maxLines = 1, TextInputType keyboardType = TextInputType.text, String? helperText}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: TextFormField(
          controller: controller,
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon, color: Colors.blue),
            helperText: helperText,
            border: InputBorder.none,
          ),
          maxLines: maxLines,
          keyboardType: keyboardType,
          validator: required ? (v) => v!.isEmpty ? '$label is required' : null : null,
        ),
      ),
    );
  }
}
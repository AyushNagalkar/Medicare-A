import 'package:flutter/material.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:typed_data';
import 'patient_details_page.dart';
import 'package:url_launcher/url_launcher.dart';
import 'add_medical_record_page.dart';

class DoctorPatientsPage extends StatefulWidget {
  const DoctorPatientsPage({super.key});

  @override
  State<DoctorPatientsPage> createState() => _DoctorPatientsPageState();
}

class _DoctorPatientsPageState extends State<DoctorPatientsPage> {
  List<Map<String, dynamic>> _linkedPatients = [];
  List<Map<String, dynamic>> _allPatients = [];
  bool _showAll = false;
  bool _loading = true;
  String? _error;

  final TextEditingController _searchController = TextEditingController();

  // Light pastel palette – no pink
  static const Color _bg = Color(0xFFF0F9FF);          // very light sky blue background
  static const Color _primary = Color(0xFF1A6BFF);     // vibrant blue
  static const Color _primaryLight = Color(0xFFD6E6FF); // light blue for chips
  static const Color _teal = Color(0xFF0ABFBC);        // teal accent
  static const Color _tealLight = Color(0xFFE6FAFA);
  static const Color _cyan = Color(0xFF06B6D4);        // cyan
  static const Color _cyanLight = Color(0xFFE0F7FA);
  static const Color _mint = Color(0xFF10B981);        // mint green for linked
  static const Color _mintLight = Color(0xFFECFDF5);
  static const Color _cardBg = Colors.white;
  static const Color _textPrimary = Color(0xFF1E293B);
  static const Color _textSecondary = Color(0xFF64748B);
  static const Color _textMuted = Color(0xFF94A3B8);
  static const Color _border = Color(0xFFE2E8F0);
  static const Color _success = Color(0xFF10B981);

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    final doctorId = AppSession.roleEntityId;
    if (doctorId == null) {
      setState(() {
        _error = 'Doctor not logged in';
        _loading = false;
      });
      return;
    }
    try {
      final linked = await ApiService.doctorPatients(doctorId);
      final all = await ApiService.getAllPatients();
      final linkedIds = linked.map((p) => p['id']).toSet();
      final allWithLinkStatus = all.map((p) {
        p['isLinked'] = linkedIds.contains(p['id']);
        return p;
      }).toList();
      setState(() {
        _linkedPatients = linked;
        _allPatients = allWithLinkStatus;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _linkPatient(String patientId, String patientCode) async {
    final doctorId = AppSession.roleEntityId;
    if (doctorId == null) return;
    try {
      await ApiService.linkPatientToDoctor(
        doctorId: doctorId,
        patientCode: patientCode,
      );
      _showSnackBar('Patient linked successfully!', isError: false);
      await _fetchData();
    } catch (e) {
      _showSnackBar('Failed to link patient: ${e.toString().replaceFirst('Exception: ', '')}', isError: true);
    }
  }

  void _showSnackBar(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(isError ? Icons.error_outline : Icons.check_circle_outline, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: const TextStyle(fontSize: 15))),
          ],
        ),
        backgroundColor: isError ? Colors.redAccent : _success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Future<void> _showLinkPatientDialog() async {
    final codeController = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Link Patient', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: _textPrimary)),
        content: TextField(
          controller: codeController,
          decoration: InputDecoration(
            labelText: 'Patient Code',
            hintText: 'e.g., PT-12345678',
            labelStyle: const TextStyle(fontSize: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          ),
          autofocus: true,
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel', style: TextStyle(fontSize: 14, color: _textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            ),
            child: const Text('Link', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (result == true && codeController.text.trim().isNotEmpty) {
      await _linkPatient('', codeController.text.trim());
    }
  }

  List<Map<String, dynamic>> get _displayList {
    final source = _showAll ? _allPatients : _linkedPatients;
    final query = _searchController.text.trim().toLowerCase();
    return source.where((p) {
      final name = '${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.toLowerCase();
      final code = (p['patient_code'] ?? '').toLowerCase();
      return query.isEmpty || name.contains(query) || code.contains(query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: _primary));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Error: $_error', style: const TextStyle(fontSize: 16, color: Colors.redAccent)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchData,
              style: ElevatedButton.styleFrom(backgroundColor: _primary),
              child: const Text('Retry', style: TextStyle(fontSize: 14)),
            ),
          ],
        ),
      );
    }

    final displayedPatients = _displayList;

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Patients', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white)),
        backgroundColor: _primary,
        elevation: 0,
        centerTitle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(20))),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(30),
            ),
            child: ToggleButtons(
              isSelected: [! _showAll, _showAll],
              onPressed: (index) => setState(() => _showAll = index == 1),
            
              selectedColor: _primary,
              color: Colors.white,
              fillColor: Colors.white,
              borderRadius: BorderRadius.circular(30),
              children: const [
                Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8), child: Text('Linked')),
                Padding(padding: EdgeInsets.symmetric(horizontal: 14, vertical: 8), child: Text('All')),
              ],
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _primary,
        onRefresh: _fetchData,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2)),
                  ],
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(fontSize: 16),
                  decoration: InputDecoration(
                    hintText: 'Search by name or patient code',
                    hintStyle: const TextStyle(fontSize: 14, color: _textMuted),
                    prefixIcon: const Icon(Icons.search, color: _primary, size: 22),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close, size: 20),
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: displayedPatients.length,
                itemBuilder: (ctx, idx) {
                  final p = displayedPatients[idx];
                  final fullName = '${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.trim();
                  final patientCode = p['patient_code'] ?? '';
                  final recordsCount = p['records_count'] ?? 0;
                  final isLinked = p['isLinked'] ?? false;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: _cardBg,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4)),
                      ],
                    ),
                    child: Column(
                      children: [
                        ListTile(
                          contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                          leading: CircleAvatar(
                            radius: 26,
                            backgroundColor: _primaryLight,
                            child: Text(
                              fullName.isNotEmpty ? fullName[0].toUpperCase() : 'P',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _primary),
                            ),
                          ),
                          title: Text(
                            fullName,
                            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _textPrimary),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Code: $patientCode • $recordsCount records',
                              style: const TextStyle(fontSize: 13, color: _textSecondary),
                            ),
                          ),
                          trailing: isLinked
                              ? Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: _mintLight,
                                    borderRadius: BorderRadius.circular(30),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.link, color: _mint, size: 16),
                                      SizedBox(width: 4),
                                      Text('Linked', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _mint)),
                                    ],
                                  ),
                                )
                              : ElevatedButton(
                                  onPressed: () => _linkPatient(p['id'], patientCode),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: _primary,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  ),
                                  child: const Text('Link', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                ),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PatientDetailsPage(patient: p),
                              ),
                            );
                          },
                        ),
                        // Quick actions row
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12, right: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              if (isLinked)
                                _buildActionChip(
                                  icon: Icons.medication_outlined,
                                  label: 'Prescribe',
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => AddMedicalRecordPage(patientId: p['id'])),
                                  ),
                                  bgColor: _cyanLight,
                                  iconColor: _cyan,
                                ),
                              const SizedBox(width: 8),
                              _buildActionChip(
                                icon: Icons.health_and_safety_outlined,
                                label: 'Summary',
                                onTap: () => _showPatientSummary(p),
                                bgColor: _primaryLight,
                                iconColor: _primary,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showLinkPatientDialog,
        tooltip: 'Link Patient by Code',
        backgroundColor: _primary,
        child: const Icon(Icons.person_add, color: Colors.white, size: 28),
      ),
    );
  }

  Widget _buildActionChip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    required Color bgColor,
    required Color iconColor,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: iconColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: iconColor),
            ),
          ],
        ),
      ),
    );
  }

  void _showPatientSummary(Map<String, dynamic> patient) async {
    final patientId = patient['id'];
    if (patientId == null) return;
    try {
      final details = await ApiService.patientDetails(patientId);
      final recentRecords = (details['records'] as List).take(3).toList();
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: DraggableScrollableSheet(
            expand: false,
            builder: (_, scrollCtrl) => Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 60,
                      height: 5,
                      decoration: BoxDecoration(color: _border, borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Patient Summary', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _textPrimary)),
                  const Divider(thickness: 1, color: _border),
                  const SizedBox(height: 12),
                  _buildInfoRow('Name', '${patient['first_name']} ${patient['last_name']}'),
                  _buildInfoRow('Patient Code', patient['patient_code']),
                  _buildInfoRow('Email', patient['email'] ?? 'N/A'),
                  const SizedBox(height: 16),
                  const Text('Recent Medical Records', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _textPrimary)),
                  const SizedBox(height: 8),
                  if (recentRecords.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      alignment: Alignment.center,
                      child: Text('No records found.', style: TextStyle(color: _textSecondary, fontSize: 14)),
                    )
                  else
                    ...recentRecords.map((r) => Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _primaryLight,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.medical_information, color: _primary, size: 20),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(r['disease'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                                    Text('Diagnosed: ${r['diagnosis_date'] ?? 'N/A'}', style: const TextStyle(fontSize: 12)),
                                  ],
                                ),
                              ),
                              Text(r['medicine'] ?? 'No meds', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                            ],
                          ),
                        )),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PatientDetailsPage(patient: patient),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                      ),
                      child: const Text('View Full Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } catch (_) {
      _showSnackBar('Could not load patient details', isError: true);
    }
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: _textSecondary)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(fontSize: 14, color: _textPrimary)),
          ),
        ],
      ),
    );
  }
}
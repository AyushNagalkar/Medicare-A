import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'add_medical_record_page.dart';
import 'package:temp/services/api_service.dart';
import 'dart:convert';
import 'dart:typed_data';

class PatientDetailsPage extends StatefulWidget {
  final Map<String, dynamic> patient;

  const PatientDetailsPage({super.key, required this.patient});

  @override
  State<PatientDetailsPage> createState() => _PatientDetailsPageState();
}

class _PatientDetailsPageState extends State<PatientDetailsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool loading = true;
  Map<String, dynamic>? patient;
  List<Map<String, dynamic>> records = [];
  List<Map<String, dynamic>> reports = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _load();
  }

  Future<void> _load() async {
    final patientId = (widget.patient['id'] ?? '').toString();
    try {
      final resp = await ApiService.patientDetails(patientId);
      if (!mounted) return;
      setState(() {
        patient = resp['patient'] as Map<String, dynamic>;
        records = (resp['records'] as List<dynamic>).cast<Map<String, dynamic>>();
        reports = (resp['reports'] as List<dynamic>).cast<Map<String, dynamic>>();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  // Upload a file (PDF, image, etc.)
  Future<void> _uploadReport() async {
    final patientId = widget.patient['id'];
    if (patientId == null) return;

    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result == null || result.files.isEmpty) return;
    final pickedFile = result.files.single;
    if (pickedFile.bytes == null) return;

    final fileName = pickedFile.name;
    final fileBytes = pickedFile.bytes!;

    final titleController = TextEditingController(text: fileName);
    final title = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report Title'),
        content: TextField(
          controller: titleController,
          decoration: const InputDecoration(labelText: 'Title'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, titleController.text.trim()),
            child: const Text('Upload'),
          ),
        ],
      ),
    );
    if (title == null || title.isEmpty) return;

    try {
      await ApiService.uploadReportWithBytes(
        patientId: patientId,
        title: title,
        fileBytes: fileBytes,
        fileName: fileName,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Report uploaded successfully!')),
      );
      await _load();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  // Create a text report (saved as .txt file)
  Future<void> _addTextReport() async {
    final patientId = widget.patient['id'];
    if (patientId == null) return;

    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Text Report'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Report Title'),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: contentCtrl,
              decoration: const InputDecoration(labelText: 'Report Content'),
              maxLines: 5,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Save')),
        ],
      ),
    );

    if (result != true) return;
    final title = titleCtrl.text.trim();
    final content = contentCtrl.text.trim();
    if (title.isEmpty || content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title and content are required')),
      );
      return;
    }

    final bytes = utf8.encode(content);
    final fileName = '$title.txt';

    try {
      await ApiService.uploadReportWithBytes(
        patientId: patientId,
        title: title,
        fileBytes: Uint8List.fromList(bytes),
        fileName: fileName,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Text report saved!')),
      );
      await _load();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  // Open a report file in the browser
  void _viewReport(String filePath, String title) async {
    final fullUrl = 'http://localhost:4000$filePath';
    final Uri uri = Uri.parse(fullUrl);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the report.')),
      );
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final p = patient ?? widget.patient;

    return Scaffold(
      appBar: AppBar(
        title: Text('${p['first_name'] ?? ''} ${p['last_name'] ?? ''}'.trim().isEmpty
            ? (widget.patient['name'] ?? 'Patient').toString()
            : '${p['first_name']} ${p['last_name']}'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Medical Records'),
            Tab(text: 'Reports'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildMedicalRecordsTab(),
          _buildReportsTab(),
        ],
      ),
      floatingActionButton: _tabController.index == 1
          ? Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                FloatingActionButton.small(
                  heroTag: 'textReport',
                  onPressed: _addTextReport,
                  tooltip: 'Add Text Report',
                  child: const Icon(Icons.text_fields),
                ),
                const SizedBox(width: 16),
                FloatingActionButton(
                  heroTag: 'fileReport',
                  onPressed: _uploadReport,
                  tooltip: 'Upload File Report',
                  child: const Icon(Icons.upload_file),
                ),
              ],
            )
          : FloatingActionButton(
              heroTag: 'medicalRecord',
              onPressed: () async {
                final result = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => AddMedicalRecordPage(patientId: widget.patient['id']),
                  ),
                );
                if (result == true) await _load();
              },
              tooltip: 'Add Medical Record',
              child: const Icon(Icons.add),
            ),
    );
  }

  Widget _buildMedicalRecordsTab() {
    if (records.isEmpty) {
      return const Center(child: Text('No medical records found.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: records.length,
      itemBuilder: (ctx, i) {
        final r = records[i];
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: ExpansionTile(
            title: Text(r['disease'] ?? 'Unknown Disease'),
            subtitle: Text('Diagnosed: ${r['diagnosis_date'] ?? 'N/A'}'),
            children: [
              ListTile(title: const Text('Medicine'), subtitle: Text(r['medicine'] ?? 'None')),
              ListTile(title: const Text('Duration'), subtitle: Text(r['duration'] ?? 'Not specified')),
              ListTile(title: const Text('Hospital'), subtitle: Text(r['hospital'] ?? 'Not specified')),
              ListTile(title: const Text('Doctor'), subtitle: Text(r['doctor_name'] ?? 'Unknown')),
              ListTile(title: const Text('Notes'), subtitle: Text(r['notes'] ?? 'No notes')),
              ListTile(title: const Text('Precautions'), subtitle: Text(r['precautions'] ?? 'None')),
              ListTile(title: const Text('Avoid'), subtitle: Text(r['avoid'] ?? 'None')),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReportsTab() {
    if (reports.isEmpty) {
      return const Center(child: Text('No reports uploaded yet.'));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(8),
      itemCount: reports.length,
      itemBuilder: (ctx, i) {
        final r = reports[i];
        final title = r['title'] ?? 'Untitled';
        final date = r['created_at']?.toString().split('T')[0] ?? '';
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          child: ListTile(
            leading: const Icon(Icons.description, color: Colors.blue),
            title: Text(title),
            subtitle: Text('Uploaded: $date'),
            trailing: IconButton(
              icon: const Icon(Icons.open_in_new),
              onPressed: () => _viewReport(r['file_path'], title),
              tooltip: 'View Report',
            ),
          ),
        );
      },
    );
  }
}
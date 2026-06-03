import 'package:flutter/material.dart';
import 'package:temp/services/api_service.dart';
import 'package:temp/services/app_session.dart';

class FamilyConnectPage extends StatefulWidget {
  const FamilyConnectPage({super.key});

  @override
  State<FamilyConnectPage> createState() => _FamilyConnectPageState();
}

class _FamilyConnectPageState extends State<FamilyConnectPage> {
  List<Map<String, dynamic>> connections = [];
  List<Map<String, dynamic>> incomingRequests = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final patientId = AppSession.roleEntityId;
    if (patientId == null) return;

    try {
      final conns = await ApiService.getFamilyConnections(patientId);
      final requests = await ApiService.getFamilyIncomingRequests(patientId);
      setState(() {
        connections = conns;
        incomingRequests = requests;
        loading = false;
      });
    } catch (e) {
      setState(() => loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _inviteFamilyMember() async {
    final TextEditingController emailCtrl = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Invite Family Member'),
        content: TextField(
          controller: emailCtrl,
          decoration: const InputDecoration(labelText: 'Family member’s email'),
          keyboardType: TextInputType.emailAddress,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Send')),
        ],
      ),
    );
    if (result == true && emailCtrl.text.isNotEmpty) {
      final patientId = AppSession.roleEntityId;
      if (patientId == null) return;
      try {
        await ApiService.sendFamilyInvite(patientId, emailCtrl.text.trim());
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Invitation sent!')));
        _loadData();
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  Future<void> _respondToRequest(String requestId, bool accept) async {
    try {
      await ApiService.respondToFamilyRequest(requestId, accept ? 'accepted' : 'rejected');
      _loadData();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _viewFamilyMemberHealth(Map<String, dynamic> member) async {
    final patientId = AppSession.roleEntityId;
    final familyPatientId = member['family_patient_id'];
    if (patientId == null || familyPatientId == null) return;
    try {
      final health = await ApiService.getFamilyMemberHealth(patientId, familyPatientId);
      final name = '${member['first_name']} ${member['last_name']}';
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text('$name – Health Summary'),
          content: SizedBox(
            width: 300,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Recent Reminders:'),
                ...(health['reminders'] as List).map((r) => ListTile(
                      title: Text(r['medicine_name']),
                      subtitle: Text(r['reminder_time']),
                      trailing: Icon(r['consumed'] ? Icons.check : Icons.access_time),
                    )),
                const Divider(),
                const Text('Recent Records:'),
                ...(health['recentRecords'] as List).map((r) => ListTile(
                      title: Text(r['disease']),
                      subtitle: Text('${r['diagnosis_date']} - ${r['medicine'] ?? ''}'),
                    )),
              ],
            ),
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Incoming requests section
            if (incomingRequests.isNotEmpty) ...[
              const Text('Pending Requests', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...incomingRequests.map((req) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.person_add),
                      title: Text('${req['first_name']} ${req['last_name']}'),
                      subtitle: Text('${req['email']} wants to connect'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.check, color: Colors.green),
                            onPressed: () => _respondToRequest(req['id'], true),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close, color: Colors.red),
                            onPressed: () => _respondToRequest(req['id'], false),
                          ),
                        ],
                      ),
                    ),
                  )),
              const SizedBox(height: 24),
            ],

            // Connected family members
            const Text('Family Members', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (connections.isEmpty)
              const Card(child: Padding(padding: EdgeInsets.all(16), child: Text('No family members connected yet.')))
            else
              ...connections.map((member) => Card(
                    child: ListTile(
                      leading: const Icon(Icons.family_restroom),
                      title: Text('${member['first_name']} ${member['last_name']}'),
                      subtitle: Text('Connected since ${member['created_at'].toString().split('T')[0]}'),
                      trailing: IconButton(
                        icon: const Icon(Icons.health_and_safety),
                        onPressed: () => _viewFamilyMemberHealth(member),
                        tooltip: 'View health status',
                      ),
                    ),
                  )),
            const SizedBox(height: 24),
            Center(
              child: ElevatedButton.icon(
                onPressed: _inviteFamilyMember,
                icon: const Icon(Icons.group_add),
                label: const Text('Invite Family Member'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
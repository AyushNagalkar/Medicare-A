import 'dart:convert';
import 'dart:typed_data';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:temp/models/session_user.dart';
import 'package:temp/services/app_session.dart';

class ApiService {
  static String get baseUrl => _baseUrl;
  static const String _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:4000/api',
  );

  static Future<void> sendFamilyInvite(String patientId, String email) async {
  final response = await http.post(
    Uri.parse('$_baseUrl/patients/$patientId/family/invite'),
    headers: await _headers(),
    body: jsonEncode({'familyMemberEmail': email}),
  );
  if (response.statusCode >= 400) {
    final body = jsonDecode(response.body);
    throw Exception(body['message'] ?? 'Invite failed.');
  }
}

 static Future<void> uploadReportWithBytes({
  required String patientId,
  required String title,
  required Uint8List fileBytes,
  required String fileName,
}) async {
  final request = http.MultipartRequest(
    'POST',
    Uri.parse('$_baseUrl/patients/$patientId/reports'),
  );
  request.fields['title'] = title;
  if (AppSession.token != null) {
    request.headers['Authorization'] = 'Bearer ${AppSession.token}';
  }

  // Create the multipart file from bytes
  final multipartFile = http.MultipartFile.fromBytes(
    'file',
    fileBytes,
    filename: fileName,
  );
  request.files.add(multipartFile);

  final streamedResponse = await request.send();
  final response = await http.Response.fromStream(streamedResponse);

  if (response.statusCode >= 400) {
    final body = jsonDecode(response.body);
    throw Exception(body['message'] ?? 'Upload failed.');
  }
}

static Future<List<Map<String, dynamic>>> getFamilyConnections(String patientId) async {
  final response = await http.get(
    Uri.parse('$_baseUrl/patients/$patientId/family/connections'),
    headers: await _headers(),
  );
  final body = jsonDecode(response.body);
  if (response.statusCode >= 400) throw Exception(body['message'] ?? 'Failed to load connections.');
  return (body['connections'] as List).cast<Map<String, dynamic>>();
}

static Future<List<Map<String, dynamic>>> getFamilyIncomingRequests(String patientId) async {
  final response = await http.get(
    Uri.parse('$_baseUrl/patients/$patientId/family/requests/incoming'),
    headers: await _headers(),
  );
  final body = jsonDecode(response.body);
  if (response.statusCode >= 400) throw Exception(body['message'] ?? 'Failed to load requests.');
  return (body['requests'] as List).cast<Map<String, dynamic>>();
}

static Future<void> respondToFamilyRequest(String requestId, String status) async {
  final response = await http.patch(
    Uri.parse('$_baseUrl/family/requests/$requestId'),
    headers: await _headers(),
    body: jsonEncode({'status': status}),
  );
  if (response.statusCode >= 400) {
    final body = jsonDecode(response.body);
    throw Exception(body['message'] ?? 'Failed to update request.');
  }
}

static Future<Map<String, dynamic>> getFamilyMemberHealth(String patientId, String familyPatientId) async {
  final response = await http.get(
    Uri.parse('$_baseUrl/patients/$patientId/family/$familyPatientId/health'),
    headers: await _headers(),
  );
  final body = jsonDecode(response.body);
  if (response.statusCode >= 400) throw Exception(body['message'] ?? 'Failed to load health data.');
  return body;
}

static Future<void> updatePatientProfile(String patientId, {String? firstName, String? lastName, String? email}) async {
  final body = <String, dynamic>{};
  if (firstName != null) body['firstName'] = firstName;
  if (lastName != null) body['lastName'] = lastName;
  if (email != null) body['email'] = email;
  final response = await http.patch(
    Uri.parse('$_baseUrl/patients/$patientId/profile'),
    headers: await _headers(),
    body: jsonEncode(body),
  );
  if (response.statusCode >= 400) {
    final err = jsonDecode(response.body);
    throw Exception(err['message'] ?? 'Update failed.');
  }
}

static Future<void> changePatientPassword(String patientId, String oldPassword, String newPassword) async {
  final response = await http.post(
    Uri.parse('$_baseUrl/patients/$patientId/change-password'),
    headers: await _headers(),
    body: jsonEncode({'oldPassword': oldPassword, 'newPassword': newPassword}),
  );
  if (response.statusCode >= 400) {
    final err = jsonDecode(response.body);
    throw Exception(err['message'] ?? 'Password change failed.');
  }
}

static Future<Map<String, int>> getPatientStats(String patientId) async {
  final response = await http.get(
    Uri.parse('$_baseUrl/patients/$patientId/stats'),
    headers: await _headers(),
  );
  if (response.statusCode >= 400) throw Exception('Failed to load stats.');
  final body = jsonDecode(response.body);
  return {
    'appointments': body['appointments'] as int,
    'reminders': body['reminders'] as int,
    'reports': body['reports'] as int,
    'records': body['records'] as int,
  };
}
static Future<Map<String, dynamic>> getDoctorProfile(String doctorId) async {
  final response = await http.get(
    Uri.parse('$_baseUrl/doctors/$doctorId/profile'),
    headers: await _headers(),
  );
  final body = jsonDecode(response.body);
  if (response.statusCode >= 400) throw Exception(body['message'] ?? 'Failed to load profile.');
  return body;
}

static Future<void> updateDoctorProfile(String doctorId, Map<String, dynamic> updates) async {
  final response = await http.patch(
    Uri.parse('$_baseUrl/doctors/$doctorId/profile'),
    headers: await _headers(),
    body: jsonEncode(updates),
  );
  if (response.statusCode >= 400) {
    final body = jsonDecode(response.body);
    throw Exception(body['message'] ?? 'Update failed.');
  }
} 

  static Future<Map<String, String>> _headers() async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (AppSession.token != null) {
      headers['Authorization'] = 'Bearer ${AppSession.token}';
    }
    return headers;
  }
  static Future<List<Map<String, dynamic>>> getAllPatients() async {
  final response = await http.get(
    Uri.parse('$_baseUrl/patients/all'),
    headers: await _headers(),
  );
  final body = jsonDecode(response.body);
  if (response.statusCode >= 400) throw Exception(body['message'] ?? 'Failed to load patients.');
  return (body['patients'] as List).cast<Map<String, dynamic>>();
}

  static Future<Map<String, dynamic>> register({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String role,
    String? registrationNumber,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/auth/register'),
      headers: await _headers(),
      body: jsonEncode({
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'password': password,
        'role': role,
        'registrationNumber': registrationNumber,
      }),
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Registration failed.');
    }
    return body;
  }

  static Future<void> login({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/auth/login'),
      headers: await _headers(),
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Login failed.');
    }

    final token = body['token'] as String;
    final user = SessionUser.fromJson(body['user'] as Map<String, dynamic>);
    final roleEntityId = body['roleEntityId'] as String?;

    AppSession.setSession(
      tokenValue: token,
      userValue: user,
      roleEntityIdValue: roleEntityId,
    );
  }

  static Future<Map<String, dynamic>> getPatientDashboard(String patientId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/patients/$patientId/dashboard'),
      headers: await _headers(),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Failed to load patient dashboard.');
    }
    return body;
  }

  static Future<Map<String, dynamic>> getDoctorDashboard(String doctorId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/doctors/$doctorId/dashboard'),
      headers: await _headers(),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Failed to load doctor dashboard.');
    }
    return body;
  }

  static Future<List<Map<String, dynamic>>> doctorAppointments(String doctorId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/doctors/$doctorId/appointments'),
      headers: await _headers(),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Failed to load appointments.');
    }
    return (body['appointments'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  static Future<void> setDoctorAppointmentStatus({
    required String doctorId,
    required String appointmentId,
    required String status,
  }) async {
    final response = await http.patch(
      Uri.parse('$_baseUrl/doctors/$doctorId/appointments/$appointmentId'),
      headers: await _headers(),
      body: jsonEncode({'status': status}),
    );
    if (response.statusCode >= 400) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'Failed to update appointment.');
    }
  }

  static Future<void> deleteDoctorAppointment({
    required String doctorId,
    required String appointmentId,
  }) async {
    final response = await http.delete(
      Uri.parse('$_baseUrl/doctors/$doctorId/appointments/$appointmentId'),
      headers: await _headers(),
    );
    if (response.statusCode >= 400) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'Failed to delete appointment.');
    }
  }

  static Future<List<Map<String, dynamic>>> doctorPatients(String doctorId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/doctors/$doctorId/patients'),
      headers: await _headers(),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Failed to load patients.');
    }
    return (body['patients'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  static Future<String> linkPatientToDoctor({
    required String doctorId,
    String? patientCode,
    String? patientId,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/doctors/$doctorId/patients/link'),
      headers: await _headers(),
      body: jsonEncode({
        'patientCode': patientCode,
        'patientId': patientId,
      }),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Failed to link patient.');
    }
    return body['patientId'] as String;
  }

  static Future<Map<String, dynamic>> patientDetails(String patientId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/patients/$patientId/details'),
      headers: await _headers(),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Failed to load patient details.');
    }
    return body;
  }

  static Future<void> addMedicalRecord({
    required String patientId,
    String? doctorId,
    required String disease,
    required String diagnosisDate,
    String? medicine,
    String? duration,
    String? hospital,
    String? doctorName,
    String? notes,
    String? precautions,
    String? avoid,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/patients/$patientId/records'),
      headers: await _headers(),
      body: jsonEncode({
        'doctorId': doctorId,
        'disease': disease,
        'diagnosisDate': diagnosisDate,
        'medicine': medicine,
        'duration': duration,
        'hospital': hospital,
        'doctorName': doctorName,
        'notes': notes,
        'precautions': precautions,
        'avoid': avoid,
      }),
    );
    if (response.statusCode >= 400) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'Failed to save medical record.');
    }
  }

  static Future<List<Map<String, dynamic>>> listDoctors() async {
    final response = await http.get(
      Uri.parse('$_baseUrl/doctors'),
      headers: await _headers(),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Failed to load doctors.');
    }
    return (body['doctors'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  static Future<List<Map<String, dynamic>>> listReminders(String patientId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/patients/$patientId/reminders'),
      headers: await _headers(),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Failed to load reminders.');
    }
    return (body['reminders'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  static Future<void> addReminder({
    required String patientId,
    required String medicineName,
    required String reminderTime,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/patients/$patientId/reminders'),
      headers: await _headers(),
      body: jsonEncode({
        'medicineName': medicineName,
        'reminderTime': reminderTime,
      }),
    );
    if (response.statusCode >= 400) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'Failed to add reminder.');
    }
  }

  static Future<void> setReminderConsumed({
    required String patientId,
    required String reminderId,
    required bool consumed,
  }) async {
    final response = await http.patch(
      Uri.parse('$_baseUrl/patients/$patientId/reminders/$reminderId'),
      headers: await _headers(),
      body: jsonEncode({'consumed': consumed}),
    );
    if (response.statusCode >= 400) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'Failed to update reminder.');
    }
  }

  static Future<List<Map<String, dynamic>>> listAppointments(String patientId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/patients/$patientId/appointments'),
      headers: await _headers(),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Failed to load appointments.');
    }
    return (body['appointments'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  static Future<void> bookAppointment({
    required String patientId,
    required String doctorId,
    required String appointmentDate,
    required String appointmentTime,
    required String reason,
  }) async {
    final response = await http.post(
      Uri.parse('$_baseUrl/patients/$patientId/appointments'),
      headers: await _headers(),
      body: jsonEncode({
        'doctorId': doctorId,
        'appointmentDate': appointmentDate,
        'appointmentTime': appointmentTime,
        'reason': reason,
      }),
    );
    if (response.statusCode >= 400) {
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'Failed to book appointment.');
    }
  }
 

  static Future<List<Map<String, dynamic>>> listReports(String patientId) async {
    final response = await http.get(
      Uri.parse('$_baseUrl/patients/$patientId/reports'),
      headers: await _headers(),
    );
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    if (response.statusCode >= 400) {
      throw Exception(body['message'] ?? 'Failed to load reports.');
    }
    return (body['reports'] as List<dynamic>).cast<Map<String, dynamic>>();
  }

  static Future<void> uploadReport({
  required String patientId,
  required String title,
  required File file,
}) async {
  // For web: file is actually a web File object, but we need to send bytes
  final request = http.MultipartRequest(
    'POST',
    Uri.parse('$_baseUrl/patients/$patientId/reports'),
  );
  request.fields['title'] = title;
  if (AppSession.token != null) {
    request.headers['Authorization'] = 'Bearer ${AppSession.token}';
  }

  // Read file as bytes (works on web and mobile)
  final bytes = await file.readAsBytes();
  final multipartFile = http.MultipartFile.fromBytes(
    'file',
    bytes,
    filename: file.path.split('/').last,
  );
  request.files.add(multipartFile);

  final streamed = await request.send();
  if (streamed.statusCode >= 400) {
    final text = await streamed.stream.bytesToString();
    try {
      final body = jsonDecode(text) as Map<String, dynamic>;
      throw Exception(body['message'] ?? 'Upload failed.');
    } catch (_) {
      throw Exception(text.isEmpty ? 'Upload failed.' : text);
    }
  }
}
}

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:temp/models/session_user.dart';
import 'package:temp/services/app_session.dart';

class ApiService {
  static const String _baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:4000/api',
  );

  static Future<Map<String, String>> _headers() async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    if (AppSession.token != null) {
      headers['Authorization'] = 'Bearer ${AppSession.token}';
    }
    return headers;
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
}

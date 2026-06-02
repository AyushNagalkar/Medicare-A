import 'package:temp/models/session_user.dart';

class AppSession {
  static String? token;
  static SessionUser? user;
  static String? roleEntityId;

  static bool get isLoggedIn => token != null && user != null;
  static bool get isDoctor => user?.role == 'doctor';
  static bool get isPatient => user?.role == 'patient';

  static void setSession({
    required String tokenValue,
    required SessionUser userValue,
    required String? roleEntityIdValue,
  }) {
    token = tokenValue;
    user = userValue;
    roleEntityId = roleEntityIdValue;
  }

  static void clear() {
    token = null;
    user = null;
    roleEntityId = null;
  }
}

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:temp/pages/login.dart';
import 'package:temp/main.dart';
import 'package:temp/services/api_service.dart';

class register_page extends StatefulWidget {
  const register_page({super.key});

  @override
  State<register_page> createState() => _MyAppState();
}

class _MyAppState extends State<register_page> {
  final TextEditingController firstName = TextEditingController();
  final TextEditingController lastName = TextEditingController();
  final TextEditingController mail = TextEditingController();
  final TextEditingController password = TextEditingController();
  final TextEditingController confirmpass = TextEditingController();
  final TextEditingController registrationNumber = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  String error = "";
  bool isDoctor = false;
  bool isLoading = false;
  bool obscurePassword = true;
  bool obscureConfirmPassword = true;

  Future<bool> register() async {
    if (password.text.trim() != confirmpass.text.trim()) {
      if (mounted) {
        setState(() => error = "Passwords do not match");
      }
      return false;
    }

    try {
      await ApiService.register(
        firstName: firstName.text.trim(),
        lastName: lastName.text.trim(),
        email: mail.text.trim(),
        password: password.text.trim(),
        role: isDoctor ? 'doctor' : 'patient',
        registrationNumber: isDoctor ? registrationNumber.text.trim() : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("User registered successfully!")),
        );
      }
      return true;
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $error")));
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme_color,
              Theme_color.withOpacity(0.82),
              Colors.white,
            ],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (context) => const login()),
                        (Route<dynamic> route) => false,
                      );
                    },
                    icon: const Icon(CupertinoIcons.back, color: Colors.white),
                  ),
                  const SizedBox(width: 4),
                  const Text(
                    "Create Account",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Card(
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Join MediCare",
                          style: TextStyle(
                            color: Colors.grey.shade900,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Set up your profile to continue.",
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          "I am a",
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: ChoiceChip(
                                label: const Text("Patient"),
                                selected: !isDoctor,
                                onSelected: (_) => setState(() => isDoctor = false),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ChoiceChip(
                                label: const Text("Doctor"),
                                selected: isDoctor,
                                onSelected: (_) => setState(() => isDoctor = true),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _inputField(firstName, "First name", icon: Icons.person_outline),
                        const SizedBox(height: 12),
                        _inputField(lastName, "Last name", icon: Icons.person_outline),
                        const SizedBox(height: 12),
                        _inputField(mail, "Email", icon: Icons.email_outlined),
                        if (isDoctor) ...[
                          const SizedBox(height: 12),
                          _inputField(
                            registrationNumber,
                            "Registration Number",
                            icon: Icons.badge_outlined,
                          ),
                        ],
                        const SizedBox(height: 12),
                        _inputField(
                          password,
                          "Password",
                          icon: Icons.lock_outline,
                          obscureText: obscurePassword,
                          suffix: IconButton(
                            onPressed: () {
                              setState(() => obscurePassword = !obscurePassword);
                            },
                            icon: Icon(
                              obscurePassword ? Icons.visibility_off : Icons.visibility,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _inputField(
                          confirmpass,
                          "Confirm Password",
                          icon: Icons.lock_outline,
                          obscureText: obscureConfirmPassword,
                          suffix: IconButton(
                            onPressed: () {
                              setState(
                                () => obscureConfirmPassword = !obscureConfirmPassword,
                              );
                            },
                            icon: Icon(
                              obscureConfirmPassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme_color,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            onPressed: isLoading
                                ? null
                                : () async {
                                    if (!_formKey.currentState!.validate()) {
                                      return;
                                    }

                                    if (password.text.trim() != confirmpass.text.trim()) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text("Password does not match!"),
                                        ),
                                      );
                                      return;
                                    }

                                    setState(() => isLoading = true);
                                    final bool registered = await register();
                                    if (mounted) {
                                      setState(() => isLoading = false);
                                    }
                                    if (!mounted || !registered) {
                                      return;
                                    }
                                    Navigator.pushAndRemoveUntil(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => const login(),
                                      ),
                                      (Route<dynamic> route) => false,
                                    );
                                  },
                            child: isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.2,
                                    ),
                                  )
                                : const Text(
                                    "Create Account",
                                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputField(
    TextEditingController controller,
    String label, {
    required IconData icon,
    bool obscureText = false,
    Widget? suffix,
  }) {
    return TextFormField(
      controller: controller,
      cursorColor: Theme_color,
      obscureText: obscureText,
      validator: (value) {
        if ((value ?? '').trim().isEmpty) {
          return 'Required';
        }
        return null;
      },
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: Theme_color),
        suffixIcon: suffix,
        filled: true,
        fillColor: Colors.grey.shade100,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Theme_color, width: 1.5),
        ),
      ),
    );
  }
}

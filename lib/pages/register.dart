import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:temp/pages/login.dart';
import 'package:temp/services/api_service.dart';
import 'app_theme.dart';

class register_page extends StatefulWidget {
  const register_page({super.key});

  @override
  State<register_page> createState() => _MyAppState();
}

class _MyAppState extends State<register_page> {
  final TextEditingController firstName        = TextEditingController();
  final TextEditingController lastName         = TextEditingController();
  final TextEditingController mail             = TextEditingController();
  final TextEditingController password         = TextEditingController();
  final TextEditingController confirmpass      = TextEditingController();
  final TextEditingController registrationNumber = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  String error = '';
  bool isDoctor = false;
  bool isLoading = false;
  bool obscurePassword = true;
  bool obscureConfirmPassword = true;

  Future<bool> register() async {
    if (password.text.trim() != confirmpass.text.trim()) {
      setState(() => error = 'Passwords do not match');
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
          const SnackBar(content: Text('Account created successfully!')),
        );
      }
      return true;
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kSurface,
      body: Stack(
        children: [
          // ── Header strip ──────────────────────
          Positioned(
            top: 0, left: 0, right: 0,
            height: 200,
            child: Container(
              decoration: const BoxDecoration(
                gradient: kHeaderGradient,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(36),
                  bottomRight: Radius.circular(36),
                ),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: -20, right: -20,
                    child: Container(
                      width: 130, height: 130,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.07),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 10, left: -15,
                    child: Container(
                      width: 90, height: 90,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.06),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ── Scrollable content ────────────────
          SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                // Back + title
                Row(
                  children: [
                    _circleIconBtn(
                      icon: CupertinoIcons.back,
                      onTap: () => Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const login()),
                        (r) => false,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Create Account',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Subtitle
                Padding(
                  padding: const EdgeInsets.only(left: 52),
                  child: Text(
                    'Join MediCare today',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.80),
                      fontSize: 14,
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                // ── Form card ─────────────────────
                Container(
                  decoration: BoxDecoration(
                    color: kCard,
                    borderRadius: BorderRadius.circular(kRadiusXL),
                    boxShadow: kElevatedShadow,
                  ),
                  padding: const EdgeInsets.fromLTRB(22, 26, 22, 26),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        // Role selector
                        const Text(
                          'I AM A',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: kTextHint,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: kPrimaryPale,
                            borderRadius: BorderRadius.circular(kRadiusMD),
                            border: Border.all(color: kBorder),
                          ),
                          child: Row(
                            children: [
                              _roleTab('Patient', !isDoctor, () => setState(() => isDoctor = false)),
                              _roleTab('Doctor',   isDoctor,  () => setState(() => isDoctor = true)),
                            ],
                          ),
                        ),

                        const SizedBox(height: 22),

                        // Name row
                        Row(
                          children: [
                            Expanded(
                              child: _field(firstName, 'First name', Icons.person_outline),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _field(lastName, 'Last name', Icons.person_outline),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        _field(mail, 'Email address', Icons.email_outlined),
                        const SizedBox(height: 14),

                        if (isDoctor) ...[
                          _field(registrationNumber, 'Registration Number', Icons.badge_outlined),
                          const SizedBox(height: 14),
                        ],

                        _field(
                          password, 'Password', Icons.lock_outline,
                          obscureText: obscurePassword,
                          suffix: _eyeButton(obscurePassword, () => setState(() => obscurePassword = !obscurePassword)),
                        ),
                        const SizedBox(height: 14),

                        _field(
                          confirmpass, 'Confirm Password', Icons.lock_outline,
                          obscureText: obscureConfirmPassword,
                          suffix: _eyeButton(obscureConfirmPassword, () => setState(() => obscureConfirmPassword = !obscureConfirmPassword)),
                        ),

                        if (error.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: kDanger.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(kRadiusSM),
                              border: Border.all(color: kDanger.withOpacity(0.25)),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.error_outline, color: kDanger, size: 18),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    error,
                                    style: const TextStyle(color: kDanger, fontSize: 13),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],

                        const SizedBox(height: 24),

                        // Create Account button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            style: kPrimaryButtonStyle,
                            onPressed: isLoading ? null : _handleRegister,
                            child: isLoading
                                ? const SizedBox(
                                    width: 22, height: 22,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : const Text('Create Account'),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Sign in link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Already have an account?',
                              style: TextStyle(color: kTextSecondary, fontSize: 14),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).pushAndRemoveUntil(
                                MaterialPageRoute(builder: (_) => const login()),
                                (r) => false,
                              ),
                              style: TextButton.styleFrom(
                                foregroundColor: kPrimary,
                                padding: const EdgeInsets.symmetric(horizontal: 6),
                              ),
                              child: const Text(
                                'Sign In',
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Helpers ──────────────────────────────────

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => isLoading = true);
    final ok = await register();
    if (mounted) setState(() => isLoading = false);
    if (!mounted || !ok) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const login()),
      (r) => false,
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    bool obscureText = false,
    Widget? suffix,
  }) {
    return TextFormField(
      controller: ctrl,
      cursorColor: kPrimary,
      obscureText: obscureText,
      style: const TextStyle(color: kTextPrimary, fontSize: 15),
      validator: (v) => (v ?? '').trim().isEmpty ? 'Required' : null,
      decoration: kInputDecoration(label: label, icon: icon, suffixIcon: suffix),
    );
  }

  Widget _eyeButton(bool obscure, VoidCallback onTap) {
    return IconButton(
      icon: Icon(
        obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
        color: kTextHint,
        size: 20,
      ),
      onPressed: onTap,
    );
  }

  Widget _roleTab(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: selected ? kPrimary : Colors.transparent,
            borderRadius: BorderRadius.circular(kRadiusSM),
            boxShadow: selected
                ? [BoxShadow(color: kPrimary.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))]
                : [],
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : kTextSecondary,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  Widget _circleIconBtn({required IconData icon, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.18),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}
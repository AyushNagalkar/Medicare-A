// ─────────────────────────────────────────────
//  MediCare – Shared Design Tokens
// ─────────────────────────────────────────────
import 'package:flutter/material.dart';

// ── Core palette ──────────────────────────────
const Color kPrimary       = Color(0xFF1565C0); // deep medical blue
const Color kPrimaryLight  = Color(0xFF1E88E5); // interactive blue
const Color kPrimaryPale   = Color(0xFFE3F2FD); // tinted surface
const Color kAccent        = Color(0xFF00ACC1); // teal accent
const Color kSuccess       = Color(0xFF2E7D32);
const Color kWarning       = Color(0xFFF57F17);
const Color kDanger        = Color(0xFFC62828);

const Color kSurface       = Color(0xFFF5F8FF); // off-white page bg
const Color kCard          = Colors.white;
const Color kBorder        = Color(0xFFDDE6F5);

const Color kTextPrimary   = Color(0xFF0D1B3E);
const Color kTextSecondary = Color(0xFF5A6A8A);
const Color kTextHint      = Color(0xFF9AABCC);

// ── Gradients ─────────────────────────────────
const LinearGradient kHeaderGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF0D47A1), Color(0xFF1976D2), Color(0xFF42A5F5)],
);

const LinearGradient kCardGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF1565C0), Color(0xFF1E88E5)],
);

// ── Radius ────────────────────────────────────
const double kRadiusXS  = 8.0;
const double kRadiusSM  = 12.0;
const double kRadiusMD  = 16.0;
const double kRadiusLG  = 24.0;
const double kRadiusXL  = 32.0;

// ── Shadows ───────────────────────────────────
List<BoxShadow> kCardShadow = [
  BoxShadow(
    color: kPrimary.withOpacity(0.08),
    blurRadius: 20,
    offset: const Offset(0, 6),
  ),
];

List<BoxShadow> kElevatedShadow = [
  BoxShadow(
    color: kPrimary.withOpacity(0.18),
    blurRadius: 28,
    offset: const Offset(0, 10),
  ),
];

// ── Typography ────────────────────────────────
const TextStyle kDisplayStyle = TextStyle(
  fontSize: 32,
  fontWeight: FontWeight.w800,
  color: Colors.white,
  letterSpacing: -0.5,
);

const TextStyle kHeadingStyle = TextStyle(
  fontSize: 22,
  fontWeight: FontWeight.w700,
  color: kTextPrimary,
  letterSpacing: -0.3,
);

const TextStyle kSubheadingStyle = TextStyle(
  fontSize: 15,
  fontWeight: FontWeight.w500,
  color: kTextSecondary,
);

const TextStyle kLabelStyle = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w600,
  color: kTextSecondary,
  letterSpacing: 0.4,
);

// ── Input decoration factory ──────────────────
InputDecoration kInputDecoration({
  required String label,
  required IconData icon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: kTextSecondary, fontSize: 14),
    prefixIcon: Icon(icon, color: kPrimaryLight, size: 20),
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: kPrimaryPale,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(kRadiusMD),
      borderSide: BorderSide.none,
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(kRadiusMD),
      borderSide: const BorderSide(color: kBorder, width: 1),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(kRadiusMD),
      borderSide: const BorderSide(color: kPrimaryLight, width: 2),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(kRadiusMD),
      borderSide: const BorderSide(color: kDanger, width: 1),
    ),
  );
}

// ── Primary button style ──────────────────────
ButtonStyle kPrimaryButtonStyle = ElevatedButton.styleFrom(
  backgroundColor: kPrimary,
  foregroundColor: Colors.white,
  minimumSize: const Size.fromHeight(52),
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(kRadiusMD),
  ),
  elevation: 0,
  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: 0.3),
);
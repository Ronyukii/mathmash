import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary brand colors (preserved for Sign In / Sign Up / Welcome screens)
  static const Color primary = Color(0xFF2F2777);
  static const Color secondary = Color(0xFF7D75FF);

  // Accent colors
  static const Color peach = Color(0xFFF9CCAB);
  static const Color purple = Color(0xFF563792);
  static const Color blue = Color(0xFF85A0FF);

  // Neutral colors
  static const Color white = Color(0xFFFFFFFF);
  static const Color dark = Color(0xFF231F3E);

  // Light Purple & Playful Pastel Theme (Picture 2 & Picture 5 inspired)
  static const Color lavenderBg = Color(0xFFF3EFFC);
  static const Color lavenderHeaderTop = Color(0xFFA78AE0);
  static const Color lavenderHeaderMid = Color(0xFF8C6CD1);
  static const Color lavenderHeaderBottom = Color(0xFF6B4BB8);
  static const Color cardBorder = Color(0xFFE5DDF8);
  static const Color softTintBlue = Color(0xFFEEF7FF);
  static const Color softTintLavender = Color(0xFFF2EDFF);
  static const Color softTintMint = Color(0xFFE8FAF0);
  static const Color softTintYellow = Color(0xFFFFF8D6);
  static const Color softTintCoral = Color(0xFFFFEFEA);
  static const Color mutedText = Color(0xFF6F6A8C);

  // Dashboard chart & accent tokens (Picture 5)
  static const Color chartDeepPurple = Color(0xFF2B2466);
  static const Color chartElectricPurple = Color(0xFF6A5BFF);
  static const Color chartSoftLilac = Color(0xFFA997F6);
  static const Color chartOrange = Color(0xFFFF6B3D);
  static const Color chartTeal = Color(0xFF3DA9B8);
  static const Color chartGreen = Color(0xFF2CC57B);
  static const Color chartOrchid = Color(0xFFC37DF2);

  // Quiz canvas tokens (Picture 2 middle screen)
  static const Color quizPurpleTop = Color(0xFFA98CE0);
  static const Color quizPurpleMid = Color(0xFF8D6BD1);
  static const Color quizPurpleBottom = Color(0xFF6D4CB8);
  static const Color quizLime = Color(0xFFC8F73B);
  static const Color quizYellow = Color(0xFFFFE14D);
  static const Color quizCorrect = Color(0xFF2ED47A);
  static const Color quizWrong = Color(0xFFFF5A72);

  // Legacy aliases kept for compatibility across existing screens
  static const Color arcadeBg = Color(0xFF231F3E);
  static const Color arcadeGold = quizYellow;
  static const Color arcadeCoral = chartOrange;
  static const Color arcadeMint = quizCorrect;
  static const Color arcadeCyan = chartTeal;

  // Supporting colors
  static const Color background = lavenderBg;
  static const Color surface = Color(0xFFFFFFFF);
  static const Color success = Color(0xFF2CC57B);
  static const Color warning = Color(0xFFE6A64C);
  static const Color error = Color(0xFFFF5A72);
}

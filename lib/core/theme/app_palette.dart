// lib/core/theme/app_palette.dart

import 'package:material_ui/material_ui.dart';

// Color definitions for the app.
class AppPalette {
  static const primary = _PrimaryColors();
  static const light = _LightColors();
  static const dark = _DarkColors();
  static const semantic = _SemanticColors();
  static const gradient = _GradientColors();
}

class _PrimaryColors {
  const _PrimaryColors();

  /// Indigo accent
  final main = const Color(0xFF6366F1);

  /// Second accent used in gradients (violet)
  final secondary = const Color(0xFF8B5CF6);
}

class _LightColors {
  const _LightColors();

  final background = const Color(0xFFF5F6FB);
  final surface = const Color(0xFFFFFFFF);
  final surfaceVariant = const Color(0xFFEEF0F8);
  final onBackground = const Color(0xFF111827);
  final onSurface = const Color(0xFF111827);
  final onSurfaceVariant = const Color(0xFF6B7280);
  final outline = const Color(0xFFE3E6F0);

  /// Soft tint of the primary color (chips, highlights)
  final primaryContainer = const Color(0xFFE0E7FF);
  final onPrimaryContainer = const Color(0xFF3730A3);
}

class _DarkColors {
  const _DarkColors();

  final background = const Color(0xFF0B0F1A);
  final surface = const Color(0xFF141A2A);
  final surfaceVariant = const Color(0xFF1E2538);
  final onBackground = const Color(0xFFF3F4F6);
  final onSurface = const Color(0xFFF3F4F6);
  final onSurfaceVariant = const Color(0xFF9CA3AF);
  final outline = const Color(0xFF2A3247);

  final primaryContainer = const Color(0xFF2E2F6B);
  final onPrimaryContainer = const Color(0xFFE0E7FF);
}

class _SemanticColors {
  const _SemanticColors();

  final error = const Color(0xFFEF4444);
  final success = const Color(0xFF10B981);
}

class _GradientColors {
  const _GradientColors();

  final LinearGradient primaryGradient = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
  );
}

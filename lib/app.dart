import 'package:flutter/material.dart';

import 'core/services/app_theme_controller.dart';
import 'features/auth/presentation/auth_gate.dart';

export 'core/services/user_role_service.dart';
export 'core/utils/auth_validators.dart';
export 'core/utils/firebase_error_message.dart';
export 'features/admin/presentation/admin_dashboard_screen.dart';
export 'features/auth/presentation/admin_login_screen.dart';
export 'features/auth/presentation/auth_gate.dart';
export 'features/auth/presentation/landing_screen.dart';
export 'features/auth/presentation/student_login_screen.dart';
export 'features/auth/presentation/student_register_screen.dart';
export 'features/student/presentation/pages/lessons_page.dart';
export 'features/student/presentation/pages/progress_page.dart';
export 'features/student/presentation/pages/quizzes_page.dart';
export 'features/student/presentation/pages/settings_page.dart';
export 'features/student/presentation/pages/student_home_page.dart';
export 'features/student/presentation/pages/student_profile_page.dart';
export 'features/student/presentation/pages/subject_list_page.dart';
export 'features/student/presentation/student_dashboard_screen.dart';

class StudySmartApp extends StatefulWidget {
  final bool initialDarkMode;

  const StudySmartApp({super.key, this.initialDarkMode = false});

  @override
  State<StudySmartApp> createState() => _StudySmartAppState();
}

class _StudySmartAppState extends State<StudySmartApp> {
  late final AppThemeController _themeController = AppThemeController(
    initialDarkMode: widget.initialDarkMode,
  );

  @override
  void dispose() {
    _themeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppThemeScope(
      controller: _themeController,
      child: AnimatedBuilder(
        animation: _themeController,
        builder: (context, _) => MaterialApp(
          title: 'Study Smart',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF5B63E6),
              onPrimary: Colors.white,
              primaryContainer: Color(0xFFE9EBFF),
              onPrimaryContainer: Color(0xFF252A73),
              secondary: Color(0xFFFF8264),
              onSecondary: Colors.white,
              secondaryContainer: Color(0xFFFFE8DF),
              onSecondaryContainer: Color(0xFF7A321F),
              tertiary: Color(0xFF36B7A5),
              onTertiary: Colors.white,
              tertiaryContainer: Color(0xFFDDF7F1),
              onTertiaryContainer: Color(0xFF164C43),
              surface: Color(0xFFFFFFFF),
              onSurface: Color(0xFF20233A),
              surfaceContainerHighest: Color(0xFFF1F2FA),
              onSurfaceVariant: Color(0xFF65687B),
              outline: Color(0xFFB9BBCD),
              outlineVariant: Color(0xFFE1E3EF),
              error: Color(0xFFCE4D56),
              onError: Colors.white,
            ),
            scaffoldBackgroundColor: const Color(0xFFF7F8FD),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFFF7F8FD),
              foregroundColor: Color(0xFF20233A),
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              centerTitle: false,
            ),
            cardTheme: CardThemeData(
              color: Colors.white,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: const BorderSide(color: Color(0xFFE5E7F2)),
              ),
            ),
            navigationBarTheme: NavigationBarThemeData(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              indicatorColor: const Color(0xFFE8EAFE),
              labelTextStyle: WidgetStateProperty.resolveWith(
                (states) => TextStyle(
                  fontSize: 12,
                  fontWeight: states.contains(WidgetState.selected)
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: states.contains(WidgetState.selected)
                      ? const Color(0xFF5B63E6)
                      : const Color(0xFF777A8E),
                ),
              ),
            ),
            dividerTheme: const DividerThemeData(
              color: Color(0xFFE5E7F2),
              thickness: 1,
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.indigo,
              brightness: Brightness.dark,
            ),
          ),
          themeMode: _themeController.themeMode,
          home: const AuthGate(),
        ),
      ),
    );
  }
}

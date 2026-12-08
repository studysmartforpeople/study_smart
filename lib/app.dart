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
export 'features/student/presentation/pages/subject_details_page.dart';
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
  static const _primary = Color(0xFF6D3BE8);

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
              primary: _primary,
              onPrimary: Colors.white,
              primaryContainer: Color(0xFFEDE5FF),
              onPrimaryContainer: Color(0xFF351477),
              secondary: Color(0xFFFFB547),
              onSecondary: Colors.white,
              secondaryContainer: Color(0xFFFFF1D5),
              onSecondaryContainer: Color(0xFF6B4300),
              tertiary: Color(0xFF16A98C),
              onTertiary: Colors.white,
              tertiaryContainer: Color(0xFFDDF7EF),
              onTertiaryContainer: Color(0xFF075D4B),
              surface: Color(0xFFFFFFFF),
              onSurface: Color(0xFF211A35),
              surfaceContainerHighest: Color(0xFFF4F0FC),
              onSurfaceVariant: Color(0xFF716A82),
              outline: Color(0xFFC9C0D8),
              outlineVariant: Color(0xFFE8E1F2),
              error: Color(0xFFCE4D56),
              onError: Colors.white,
            ),
            scaffoldBackgroundColor: const Color(0xFFF8F6FC),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFFF8F6FC),
              foregroundColor: Color(0xFF211A35),
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              centerTitle: false,
            ),
            cardTheme: CardThemeData(
              color: Colors.white,
              surfaceTintColor: Colors.transparent,
              elevation: 1,
              shadowColor: Color(0x186D3BE8),
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: const BorderSide(color: Color(0xFFECE6F5)),
              ),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: const Color(0xFFF8F6FC),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 17,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: Color(0xFFE8E1F2)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: Color(0xFFE8E1F2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: const BorderSide(color: _primary, width: 1.8),
              ),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            navigationBarTheme: NavigationBarThemeData(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              indicatorColor: const Color(0xFFEDE5FF),
              height: 72,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              labelTextStyle: WidgetStateProperty.resolveWith(
                (states) => TextStyle(
                  fontSize: 12,
                  fontWeight: states.contains(WidgetState.selected)
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: states.contains(WidgetState.selected)
                      ? _primary
                      : const Color(0xFF81798F),
                ),
              ),
            ),
            dividerTheme: const DividerThemeData(
              color: Color(0xFFECE6F5),
              thickness: 1,
            ),
            snackBarTheme: SnackBarThemeData(
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: _primary,
              brightness: Brightness.dark,
            ),
            scaffoldBackgroundColor: const Color(0xFF15111F),
            appBarTheme: const AppBarTheme(
              backgroundColor: Color(0xFF15111F),
              surfaceTintColor: Colors.transparent,
              elevation: 0,
            ),
            cardTheme: CardThemeData(
              color: const Color(0xFF211B2E),
              surfaceTintColor: Colors.transparent,
              elevation: 1,
              margin: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
                side: const BorderSide(color: Color(0xFF332A43)),
              ),
            ),
            navigationBarTheme: NavigationBarThemeData(
              backgroundColor: const Color(0xFF211B2E),
              surfaceTintColor: Colors.transparent,
              indicatorColor: const Color(0xFF39275E),
              height: 72,
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            ),
          ),
          themeMode: _themeController.themeMode,
          home: const AuthGate(),
        ),
      ),
    );
  }
}

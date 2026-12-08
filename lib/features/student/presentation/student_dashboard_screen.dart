import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/firebase_error_message.dart';
import '../../auth/presentation/landing_screen.dart';
import '../data/learning_language.dart';
import '../data/learning_progress_repository.dart';
import '../data/preferred_language_repository.dart';
import '../data/profile_photo_repository.dart';
import 'pages/lessons_page.dart';
import 'pages/quizzes_page.dart';
import 'pages/settings_page.dart';
import 'pages/student_home_page.dart';
import 'pages/student_profile_page.dart';
import 'pages/subject_list_page.dart';

class StudentDashboardScreen extends StatefulWidget {
  final User user;

  const StudentDashboardScreen({super.key, required this.user});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  int _selectedIndex = 0;
  late final Stream<Uint8List?> _profilePhotoStream;
  late final Stream<LearningLanguage> _languageStream;
  final _learningProgressRepository = const LearningProgressRepository();

  @override
  void initState() {
    super.initState();
    _profilePhotoStream = const ProfilePhotoRepository().watch(widget.user.uid);
    _languageStream = const PreferredLanguageRepository().watch(
      widget.user.uid,
    );
  }

  void _selectPage(int index) {
    setState(() => _selectedIndex = index);
    Navigator.of(context).pop();
  }

  void _openSettings() {
    Navigator.of(context).pop();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: SettingsPage(userId: widget.user.uid, onLogout: _logout),
        ),
      ),
    );
  }

  void _openSubjects() {
    setState(() => _selectedIndex = 1);
  }

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LandingScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final signedInUser = FirebaseAuth.instance.currentUser ?? widget.user;
    final drawerName = signedInUser.displayName?.trim();
    final displayedName = drawerName == null || drawerName.isEmpty
        ? 'Study Smart Student'
        : drawerName;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6D3BE8), Color(0xFFA783FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
            const SizedBox(width: 11),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Study Smart',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w800, height: 1.1),
                ),
                Text(
                  'LEARN AT YOUR PACE',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 9,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Logout',
            style: IconButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              foregroundColor: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            UserAccountsDrawerHeader(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF6D3BE8), Color(0xFF9B74FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              accountName: Text(displayedName),
              accountEmail: Text(signedInUser.email ?? ''),
              currentAccountPicture: StreamBuilder<Uint8List?>(
                stream: _profilePhotoStream,
                builder: (context, snapshot) {
                  final photoBytes = snapshot.data;
                  return Tooltip(
                    message: snapshot.hasError
                        ? 'Profile photo could not be loaded.'
                        : 'Profile photo',
                    child: CircleAvatar(
                      backgroundColor: Colors.white,
                      backgroundImage: photoBytes == null
                          ? null
                          : MemoryImage(photoBytes),
                      child: snapshot.hasError
                          ? const Icon(
                              Icons.broken_image_rounded,
                              color: Colors.red,
                            )
                          : photoBytes == null
                          ? Text(
                              displayedName.substring(0, 1).toUpperCase(),
                              style: const TextStyle(
                                fontSize: 24,
                                color: Colors.indigo,
                              ),
                            )
                          : null,
                    ),
                  );
                },
              ),
            ),
            _DrawerItem(
              label: 'Home',
              icon: Icons.home_rounded,
              selected: _selectedIndex == 0,
              onTap: () => _selectPage(0),
            ),
            _DrawerItem(
              label: 'My Subjects',
              icon: Icons.menu_book_rounded,
              selected: _selectedIndex == 1,
              onTap: () => _selectPage(1),
            ),
            _DrawerItem(
              label: 'Lessons',
              icon: Icons.library_books_rounded,
              selected: _selectedIndex == 2,
              onTap: () => _selectPage(2),
            ),
            _DrawerItem(
              label: 'Quizzes',
              icon: Icons.quiz_rounded,
              selected: _selectedIndex == 3,
              onTap: () => _selectPage(3),
            ),
            _DrawerItem(
              label: 'My Profile & Progress',
              icon: Icons.person_rounded,
              selected: _selectedIndex == 4,
              onTap: () => _selectPage(4),
            ),
            _DrawerItem(
              label: 'Settings',
              icon: Icons.settings_rounded,
              selected: false,
              onTap: _openSettings,
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Logout'),
              onTap: _logout,
            ),
          ],
        ),
      ),
      body: StreamBuilder<LearningLanguage>(
        stream: _languageStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: SelectableText(
                  firebaseErrorMessage(
                    snapshot.error!,
                    action: 'Loading your learning language',
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final language = snapshot.data!;
          final pages = <Widget>[
            StudentHomePage(
              user: widget.user,
              progressRepository: _learningProgressRepository,
              language: language,
              onChooseSubjects: _openSubjects,
            ),
            SubjectListPage(
              userId: widget.user.uid,
              progressRepository: _learningProgressRepository,
            ),
            LessonsPage(
              userId: widget.user.uid,
              progressRepository: _learningProgressRepository,
              language: language,
              onChooseSubjects: _openSubjects,
            ),
            QuizzesPage(
              userId: widget.user.uid,
              progressRepository: _learningProgressRepository,
              language: language,
              onChooseSubjects: _openSubjects,
            ),
            StudentProfilePage(user: widget.user),
          ];
          return IndexedStack(index: _selectedIndex, children: pages);
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (value) =>
            setState(() => _selectedIndex = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_rounded), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.menu_book_rounded),
            label: 'Subjects',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_books_rounded),
            label: 'Lessons',
          ),
          NavigationDestination(
            icon: Icon(Icons.quiz_rounded),
            label: 'Quizzes',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      child: ListTile(
        selected: selected,
        selectedTileColor: scheme.primaryContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: Icon(
          icon,
          color: selected ? scheme.primary : scheme.onSurfaceVariant,
        ),
        title: Text(
          label,
          style: TextStyle(
            color: selected ? scheme.primary : scheme.onSurface,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        onTap: onTap,
      ),
    );
  }
}

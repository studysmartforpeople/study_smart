import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../../core/utils/auth_validators.dart';
import '../../../core/utils/date_of_birth_format.dart';
import '../../../core/utils/firebase_error_message.dart';
import '../data/student_registration_repository.dart';
import '../../student/presentation/student_dashboard_screen.dart';
import 'auth_screen_frame.dart';
import 'student_login_screen.dart';

class StudentRegisterScreen extends StatefulWidget {
  final StudentRegistrationRepository repository;

  const StudentRegisterScreen({
    super.key,
    this.repository = const StudentRegistrationRepository(),
  });

  @override
  State<StudentRegisterScreen> createState() => _StudentRegisterScreenState();
}

class _StudentRegisterScreenState extends State<StudentRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  DateTime? _dateOfBirth;
  bool _isLoading = false;
  bool _showPassword = false;
  bool _showConfirmPassword = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _pickDateOfBirth(FormFieldState<DateTime> field) async {
    final today = DateTime.now();
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(today.year - 18, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime(today.year, today.month, today.day),
    );
    if (selectedDate == null || !mounted) return;

    final dateOnly = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day,
    );
    setState(() => _dateOfBirth = dateOnly);
    field.didChange(dateOnly);
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    var authAccountAvailable = false;
    try {
      final email = _emailController.text.trim();
      final password = _passwordController.text;
      final currentUser = FirebaseAuth.instance.currentUser;
      User? user;

      if (currentUser != null &&
          currentUser.email?.toLowerCase() == email.toLowerCase()) {
        final existingProfile = await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .get();
        if (existingProfile.exists) {
          throw FirebaseAuthException(
            code: 'email-already-in-use',
            message:
                'A profile already exists for this account. Please sign in.',
          );
        }
        user = currentUser;
      } else {
        final credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: password);
        user = credential.user;
      }

      if (user == null) {
        throw StateError('Firebase Authentication returned no user account.');
      }
      authAccountAvailable = true;

      final firstName = _firstNameController.text.trim();
      final lastName = _lastNameController.text.trim();
      final fullName = '$firstName $lastName';
      final dateOfBirth = _dateOfBirth;
      if (dateOfBirth == null) {
        throw StateError('Select a date of birth before registering.');
      }
      final studentCode = await widget.repository.createStudentProfile(
        uid: user.uid,
        fullName: fullName,
        firstName: firstName,
        lastName: lastName,
        email: user.email ?? email,
        dateOfBirth: dateOfBirth,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Registration successful. Your Student Code is $studentCode.',
          ),
        ),
      );
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => StudentDashboardScreen(user: user!)),
        (_) => false,
      );
    } catch (e) {
      if (!mounted) return;
      final recoveryHint = authAccountAvailable
          ? ' Your authentication account is intact. After resolving the reported issue, press Register again to retry saving the profile.'
          : '';
      if (e is FirebaseAuthException && e.code == 'email-already-in-use') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'This Gmail already has an account. Sign in with that account.',
            ),
            duration: const Duration(seconds: 10),
            action: SnackBarAction(
              label: 'Sign in',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => StudentLoginScreen(
                      initialEmail: _emailController.text.trim(),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${firebaseErrorMessage(e, action: 'Student registration')}$recoveryHint',
          ),
          duration: const Duration(seconds: 10),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthScreenFrame(
      appBarTitle: 'Student Registration',
      maxWidth: 560,
      title: 'Create your student account',
      subtitle: 'A few details are all you need to get started.',
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _firstNameController,
                    decoration: const InputDecoration(
                      labelText: 'First Name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? 'First name is required.'
                        : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _lastNameController,
                    decoration: const InputDecoration(labelText: 'Last Name'),
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                        ? 'Last name is required.'
                        : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Gmail',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Email is required.';
                }
                final email = value.trim();
                if (!isValidGmail(email)) {
                  return 'Enter a valid Gmail address ending in @gmail.com.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            FormField<DateTime>(
              initialValue: _dateOfBirth,
              validator: (value) =>
                  value == null ? 'Date of birth is required.' : null,
              builder: (field) => InkWell(
                onTap: () => _pickDateOfBirth(field),
                borderRadius: BorderRadius.circular(16),
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Date of Birth',
                    prefixIcon: const Icon(Icons.cake_rounded),
                    errorText: field.errorText,
                  ),
                  child: Text(
                    _dateOfBirth == null
                        ? 'Select date of birth'
                        : formatDateOfBirth(_dateOfBirth!),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _passwordController,
              obscureText: !_showPassword,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  onPressed: () => setState(() {
                    _showPassword = !_showPassword;
                  }),
                  tooltip: _showPassword ? 'Hide password' : 'Show password',
                  icon: Icon(
                    _showPassword ? Icons.visibility_off : Icons.visibility,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Password is required.';
                }
                if (value.length < 8) {
                  return 'Password must contain at least 8 characters.';
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: !_showConfirmPassword,
              decoration: InputDecoration(
                labelText: 'Confirm Password',
                prefixIcon: const Icon(Icons.lock_reset_rounded),
                suffixIcon: IconButton(
                  onPressed: () => setState(() {
                    _showConfirmPassword = !_showConfirmPassword;
                  }),
                  tooltip: _showConfirmPassword
                      ? 'Hide confirm password'
                      : 'Show confirm password',
                  icon: Icon(
                    _showConfirmPassword
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Please confirm your password.';
                }
                if (value != _passwordController.text) {
                  return 'Passwords do not match.';
                }
                return null;
              },
            ),
            const SizedBox(height: 22),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SizedBox(
                    height: 56,
                    child: FilledButton.icon(
                      onPressed: _register,
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: const Text('Create account'),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => StudentLoginScreen(
                    initialEmail: _emailController.text.trim(),
                  ),
                ),
              ),
              child: const Text('Already have an account? Sign in'),
            ),
          ],
        ),
      ),
    );
  }
}

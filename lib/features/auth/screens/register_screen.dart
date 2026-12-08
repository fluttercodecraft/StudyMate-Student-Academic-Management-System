import 'package:flutter/material.dart';
import 'package:study_mate/core/constants/app_constants.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_dropdown.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';
import 'package:study_mate/data/dummy_data.dart';
import 'package:study_mate/core/services/study_mate_auth_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_mate/features/auth/screens/login_screen.dart';
import 'package:study_mate/features/student/screens/student_dashboard_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_dashboard_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _subjectCtrl = TextEditingController();

  bool _isStudent = true;
  bool _obscure = true;
  bool _loading = false;

  String? _dept;
  int? _sem;
  String? _section;

  Color get _accent => _isStudent ? AppColors.primary : AppColors.secondary;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _subjectCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_loading || !_formKey.currentState!.validate()) return;

    if (_dept == null) {
      UiHelper.showSnackBar(context, 'Please select your department.');
      return;
    }

    if (_isStudent && (_sem == null || _section == null)) {
      UiHelper.showSnackBar(
        context,
        'Please select your semester and section.',
      );
      return;
    }

    final role = _isStudent
        ? AppConstants.roleStudent
        : AppConstants.roleTeacher;

    setState(() => _loading = true);
    try {
      final result = await StudyMateAuthService.instance.signUp(
        name: _nameCtrl.text.trim(),
        email: _emailCtrl.text.trim().toLowerCase(),
        password: _passCtrl.text,
        role: role,
        department: _dept!,
        semester: _isStudent ? _sem : null,
        section: _isStudent ? _section : null,
        subject: !_isStudent && _subjectCtrl.text.trim().isNotEmpty
            ? _subjectCtrl.text.trim()
            : null,
      );

      if (!mounted) return;
      if (result.emailConfirmationRequired) {
        UiHelper.showSnackBar(
          context,
          'Account created. Check your email and confirm it before logging in.',
          isSuccess: true,
        );
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
        return;
      }

      if (result.approvalPending) {
        UiHelper.showSnackBar(
          context,
          'Teacher account created. It will be available after administrator approval.',
          isSuccess: true,
        );
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (_) => false,
        );
        return;
      }

      final user = result.user;
      if (user == null) {
        throw const AuthException('Account was created but no profile was returned.');
      }

      AppDataStore.instance.setAuthenticatedUser(user);
      UiHelper.showSnackBar(
        context,
        'Account created successfully!',
        isSuccess: true,
      );
      final destination = user.role.toLowerCase() == 'teacher'
          ? const TeacherDashboard()
          : const StudentDashboardScreen();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => destination),
        (_) => false,
      );
    } on AuthException catch (e) {
      if (mounted) {
        UiHelper.showSnackBar(context, e.message, isSuccess: false);
      }
    } catch (e) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Registration failed. Please try again.',
          isSuccess: false,
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _goToLogin() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                _header(context),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'I am a',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: _roleCard(
                                'Student',
                                Icons.school_rounded,
                                true,
                                AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _roleCard(
                                'Teacher',
                                Icons.co_present_rounded,
                                false,
                                AppColors.secondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        AppTextField(
                          controller: _nameCtrl,
                          label: 'Full name',
                          prefixIcon: Icons.person_outline_rounded,
                          focusColor: _accent,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Please enter your name'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _emailCtrl,
                          label: 'Email',
                          prefixIcon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                          focusColor: _accent,
                          validator: (v) {
                            final value = v?.trim() ?? '';
                            if (value.isEmpty) return 'Please enter your email';
                            if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(value)) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _passCtrl,
                          label: 'Password',
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: _obscure,
                          focusColor: _accent,
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          validator: (v) => (v == null || v.length < 6)
                              ? 'Use at least 6 characters'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        AppTextField(
                          controller: _confirmCtrl,
                          label: 'Confirm password',
                          prefixIcon: Icons.lock_outline_rounded,
                          obscureText: _obscure,
                          focusColor: _accent,
                          validator: (v) => v != _passCtrl.text
                              ? 'Passwords do not match'
                              : null,
                        ),
                        const SizedBox(height: 26),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: _isStudent
                              ? _studentFields()
                              : _teacherFields(),
                        ),
                        const SizedBox(height: 28),
                        AppButton(
                          label: _isStudent
                              ? 'Create Student Account'
                              : 'Create Teacher Account',
                          backgroundColor: _accent,
                          height: 54,
                          borderRadius: 16,
                          isLoading: _loading,
                          onPressed: _register,
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Already have an account? ',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                              GestureDetector(
                                onTap: _goToLogin,
                                child: Text(
                                  'Login',
                                  style: TextStyle(
                                    color: _accent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _studentFields() {
    return Column(
      key: const ValueKey('student'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(
          'Your class',
          'Used to show you the right classes and attendance.',
        ),
        AcademicPicker(
          accent: _accent,
          department: _dept,
          semester: _sem,
          section: _section,
          onDepartment: (v) => setState(() => _dept = v),
          onSemester: (v) => setState(() => _sem = v),
          onSection: (v) => setState(() => _section = v),
        ),
      ],
    );
  }

  Widget _teacherFields() {
    return Column(
      key: const ValueKey('teacher'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel('Your department', 'Tell us where you teach.'),
        AppDropdown<String>(
          value: _dept,
          label: 'Department',
          prefixIcon: Icons.apartment_rounded,
          focusColor: _accent,
          items: Academic.departments
              .map(
                (d) => DropdownMenuItem(
                  value: d,
                  child: Text(
                    d,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              )
              .toList(),
          onChanged: (v) => setState(() => _dept = v),
          validator: (v) => v == null ? 'Please select your department' : null,
        ),
        const SizedBox(height: 14),
        AppTextField(
          controller: _subjectCtrl,
          label: 'Subject / specialization (optional)',
          prefixIcon: Icons.menu_book_outlined,
          focusColor: _accent,
        ),
      ],
    );
  }

  Widget _sectionLabel(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleCard(String label, IconData icon, bool student, Color color) {
    final selected = _isStudent == student;
    return GestureDetector(
      onTap: () => setState(() {
        _isStudent = student;
        _dept = null;
        _sem = null;
        _section = null;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: .1) : AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color : AppColors.borderLight,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: selected ? color : AppColors.textSecondary,
              size: 30,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: selected ? color : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        24,
        MediaQuery.of(context).padding.top + 28,
        24,
        32,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            _accent,
            _isStudent ? AppColors.primaryDark : AppColors.teacherDark,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.school_rounded,
              color: AppColors.surface,
              size: 30,
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Create your account',
            style: TextStyle(
              color: AppColors.surface,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _isStudent
                ? 'Join your class on StudyMate.'
                : 'Set up your teacher profile.',
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

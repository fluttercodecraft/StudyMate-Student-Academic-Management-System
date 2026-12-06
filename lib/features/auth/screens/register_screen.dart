import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:study_mate/features/auth/screens/login_screen.dart';
import 'package:study_mate/features/student/screens/student_dashboard_screen.dart';
import 'package:study_mate/features/teacher/screens/teacher_dashboard_screen.dart';
import 'package:study_mate/core/widgets/academic_picker.dart';
import 'package:study_mate/core/theme/app_colors.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const Color studentColor = AppColors.primary;
  static const Color teacherColor = AppColors.secondary;
  static const Color background = AppColors.background;
  static const Color textDark = AppColors.textPrimary;
  static const Color textGrey = AppColors.textSecondary;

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

  Color get _accent => _isStudent ? studentColor : teacherColor;

  SupabaseClient get _supabase => Supabase.instance.client;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    _subjectCtrl.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  String _authMessage(AuthException e) {
    final message = e.message.toLowerCase();

    if (message.contains('already registered') ||
        message.contains('already exists') ||
        message.contains('user already')) {
      return 'This email is already registered. Please log in.';
    }

    if (message.contains('invalid') && message.contains('email')) {
      return 'Please enter a valid email address.';
    }

    if (message.contains('password') &&
        (message.contains('weak') || message.contains('short'))) {
      return 'Your password is too weak. Use a stronger password.';
    }

    if (message.contains('network') ||
        message.contains('socket') ||
        message.contains('connection')) {
      return 'Network error. Please check your internet connection.';
    }

    return e.message;
  }

  // ================= REGISTRATION =================

  Future<void> _register() async {
    if (_loading) return;

    if (!_formKey.currentState!.validate()) return;

    if (_dept == null) {
      _snack('Please select your department.');
      return;
    }

    if (_isStudent && (_sem == null || _section == null)) {
      _snack('Please select your semester and section.');
      return;
    }

    final bool isStudent = _isStudent;

    final String name = _nameCtrl.text.trim();
    final String email = _emailCtrl.text.trim().toLowerCase();
    final String department = _dept!;

    final String role = isStudent ? 'student' : 'teacher';

    final Map<String, dynamic> metadata = {
      'name': name,
      'role': role,
      'department': department,
      if (isStudent) 'semester': _sem.toString(),
      if (isStudent) 'section': _section,
      if (!isStudent && _subjectCtrl.text.trim().isNotEmpty)
        'subject': _subjectCtrl.text.trim(),
    };

    setState(() {
      _loading = true;
    });

    try {
      // Create account in Supabase Authentication.
      final AuthResponse response =
      await _supabase.auth.signUp(
        email: email,
        password: _passCtrl.text,
        data: metadata,
      );

      if (!mounted) return;

      if (response.user == null) {
        _snack('Account creation failed. Please try again.');
        return;
      }

      // Supabase may require email verification.
      if (response.session == null) {
        _snack(
          'Account created successfully! Please verify your email and then log in.',
        );

        await Future.delayed(const Duration(milliseconds: 1200));

        if (!mounted) return;

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => LoginScreen(),
          ),
              (route) => false,
        );

        return;
      }

      // Account is immediately authenticated.
      // The database trigger creates the profiles record.

      _snack('Account created successfully!');

      await Future.delayed(const Duration(milliseconds: 500));

      if (!mounted) return;

      if (isStudent) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => const StudentDashboardScreen(),
          ),
              (route) => false,
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => const TeacherDashboard(),
          ),
              (route) => false,
        );
      }
    } on AuthException catch (e) {
      _snack(_authMessage(e));
    } catch (e) {
      _snack('Registration failed: $e');
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  // ================= LOGIN NAVIGATION =================

  void _goToLogin() {
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => LoginScreen(),
        ),
      );
    }
  }

  // ================= MAIN UI =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SingleChildScrollView(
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
                        color: textDark,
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
                            studentColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _roleCard(
                            'Teacher',
                            Icons.co_present_rounded,
                            false,
                            teacherColor,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    _field(
                      controller: _nameCtrl,
                      label: 'Full name',
                      icon: Icons.person_outline_rounded,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return 'Please enter your name';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 14),

                    _field(
                      controller: _emailCtrl,
                      label: 'Email',
                      icon: Icons.mail_outline_rounded,
                      keyboard: TextInputType.emailAddress,
                      validator: (v) {
                        final value = v?.trim() ?? '';

                        if (value.isEmpty) {
                          return 'Please enter your email';
                        }

                        if (!RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(value)) {
                          return 'Enter a valid email address';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 14),

                    _field(
                      controller: _passCtrl,
                      label: 'Password',
                      icon: Icons.lock_outline_rounded,
                      obscure: _obscure,
                      suffix: IconButton(
                        onPressed: () {
                          setState(() {
                            _obscure = !_obscure;
                          });
                        },
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          color: textGrey,
                        ),
                      ),
                      validator: (v) {
                        if (v == null || v.length < 6) {
                          return 'Use at least 6 characters';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 14),

                    _field(
                      controller: _confirmCtrl,
                      label: 'Confirm password',
                      icon: Icons.lock_outline_rounded,
                      obscure: _obscure,
                      validator: (v) {
                        if (v != _passCtrl.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),

                    const SizedBox(height: 26),

                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: _isStudent
                          ? _studentFields()
                          : _teacherFields(),
                    ),

                    const SizedBox(height: 28),

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _register,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _accent,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                            : Text(
                          _isStudent
                              ? 'Create Student Account'
                              : 'Create Teacher Account',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Already have an account? ',
                            style: TextStyle(
                              color: textGrey,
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
    );
  }

  // ================= STUDENT FIELDS =================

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
          onDepartment: (v) {
            setState(() {
              _dept = v;
            });
          },
          onSemester: (v) {
            setState(() {
              _sem = v;
            });
          },
          onSection: (v) {
            setState(() {
              _section = v;
            });
          },
        ),
      ],
    );
  }

  // ================= TEACHER FIELDS =================

  Widget _teacherFields() {
    return Column(
      key: const ValueKey('teacher'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionLabel(
          'Your department',
          'Tell us where you teach.',
        ),

        DropdownButtonFormField<String>(
          initialValue: _dept,
          isExpanded: true,
          decoration: _decoration(
            'Department',
            Icons.apartment_rounded,
          ),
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
          onChanged: (v) {
            setState(() {
              _dept = v;
            });
          },
          validator: (v) {
            if (v == null) {
              return 'Please select your department';
            }
            return null;
          },
        ),

        const SizedBox(height: 14),

        _field(
          controller: _subjectCtrl,
          label: 'Subject / specialization (optional)',
          icon: Icons.menu_book_outlined,
        ),
      ],
    );
  }

  // ================= SECTION LABEL =================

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
              color: textDark,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              color: textGrey,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ================= ROLE CARD =================

  Widget _roleCard(
      String label,
      IconData icon,
      bool student,
      Color color,
      ) {
    final selected = _isStudent == student;

    return GestureDetector(
      onTap: () {
        setState(() {
          _isStudent = student;
          _dept = null;
          _sem = null;
          _section = null;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: .1)
              : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected
                ? color
                : AppColors.borderLight,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: selected ? color : textGrey,
              size: 30,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: selected ? color : textGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ================= HEADER =================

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
            _isStudent
                ? AppColors.primaryDark
                : AppColors.teacherDark,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(34),
        ),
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
              color: Colors.white,
              size: 30,
            ),
          ),

          const SizedBox(height: 18),

          const Text(
            'Create your account',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            _isStudent
                ? 'Join your class on StudyMate.'
                : 'Set up your teacher profile.',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  // ================= INPUT DECORATION =================

  InputDecoration _decoration(
      String label,
      IconData icon, {
        Widget? suffix,
      }) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(
        color: textGrey,
        fontSize: 13.5,
      ),
      prefixIcon: Icon(
        icon,
        color: textGrey,
        size: 21,
      ),
      suffixIcon: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 16,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.borderLight,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.borderLight,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: _accent,
          width: 1.6,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Colors.redAccent,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Colors.redAccent,
          width: 1.6,
        ),
      ),
    );
  }

  // ================= TEXT FIELD =================

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    bool obscure = false,
    Widget? suffix,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      validator: validator,
      style: const TextStyle(fontSize: 14.5),
      decoration: _decoration(
        label,
        icon,
        suffix: suffix,
      ),
    );
  }
}

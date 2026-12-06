import 'package:flutter/material.dart';
import 'package:study_mate/core/services/supabase_auth_compat.dart';
import 'package:study_mate/core/theme/app_colors.dart';
import 'package:study_mate/core/utils/ui_helper.dart';
import 'package:study_mate/core/widgets/custom_button.dart';
import 'package:study_mate/core/widgets/custom_card.dart';
import 'package:study_mate/core/widgets/custom_text_field.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  bool _isLoading = false;

  Future<void> _resetPassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      await SupabaseAuthCompat.instance.sendPasswordResetEmail(
        email: _emailController.text.trim().toLowerCase(),
      );

      if (!mounted) return;
      UiHelper.showSnackBar(
        context,
        'Password reset email sent! Please check your inbox.',
        isSuccess: true,
      );
      Navigator.pop(context);
    } on AuthException catch (e) {
      String message = 'Failed to send reset link';
      final msg = e.message.toLowerCase();
      final code = e.code?.toLowerCase() ?? '';

      if (code == 'user-not-found' || msg.contains('not found')) {
        message = 'No account registered with this email';
      } else if (code == 'invalid-email' || msg.contains('valid email')) {
        message = 'Please enter a valid email address';
      } else if (e.message.isNotEmpty) {
        message = e.message;
      }

      if (mounted) UiHelper.showSnackBar(context, message, isSuccess: false);
    } catch (_) {
      if (mounted) {
        UiHelper.showSnackBar(
          context,
          'Something went wrong. Please try again.',
          isSuccess: false,
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black26),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 25),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    Center(
                      child: Container(
                        width: 85,
                        height: 85,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Icon(
                          Icons.lock_reset_rounded,
                          color: AppColors.surface,
                          size: 48,
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    const Center(
                      child: Text(
                        'Forgot Password?',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Center(
                      child: Text(
                        'Enter your registered email to receive a password reset link',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(height: 35),
                    const FormFieldLabel(text: 'Email Address'),
                    AppTextField(
                      controller: _emailController,
                      hint: 'Enter your email',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter your email';
                        }
                        final emailRegex = RegExp(
                          r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$',
                        );
                        if (!emailRegex.hasMatch(value.trim())) {
                          return 'Please enter a valid email address';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 25),
                    AppButton(
                      label: 'Send Reset Link',
                      isLoading: _isLoading,
                      height: 55,
                      borderRadius: 14,
                      onPressed: _resetPassword,
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Remembered your password?',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text(
                            'Login',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

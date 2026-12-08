import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_mate/core/services/supabase_service.dart';
import 'package:study_mate/models/user_model.dart';

class StudyMateAuthResult {
  final UserModel? user;
  final bool emailConfirmationRequired;
  final bool approvalPending;

  const StudyMateAuthResult({
    this.user,
    this.emailConfirmationRequired = false,
    this.approvalPending = false,
  });
}

class StudyMateAuthService {
  StudyMateAuthService._();

  static final StudyMateAuthService instance = StudyMateAuthService._();

  SupabaseClient get _client => SupabaseService.client;

  Future<UserModel> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email.trim().toLowerCase(),
      password: password,
    );

    final authUser = response.user;
    if (authUser == null) {
      throw const AuthException('Invalid email or password.');
    }

    final profile = await _loadProfile(authUser.id);
    final active = profile['is_active'] ?? profile['isActive'] ?? true;
    if (active != true) {
      await _client.auth.signOut();
      throw const AuthException(
        'Your account is waiting for administrator approval.',
      );
    }

    return _toUserModel(profile, authUser.id, authUser.email ?? email);
  }

  Future<StudyMateAuthResult> signUp({
    required String name,
    required String email,
    required String password,
    required String role,
    required String department,
    int? semester,
    String? section,
    String? subject,
  }) async {
    final normalizedRole = role.toLowerCase();
    if (normalizedRole != 'student' && normalizedRole != 'teacher') {
      throw const AuthException('Only student and teacher registration is allowed.');
    }

    final response = await _client.auth.signUp(
      email: email.trim().toLowerCase(),
      password: password,
      data: {
        'name': name.trim(),
        'role': normalizedRole,
        'department': department,
        if (semester != null) 'semester': semester.toString(),
        if (section != null) 'section': section,
        if (subject case final value? when value.trim().isNotEmpty)
          'subject': value.trim(),
      },
    );

    final authUser = response.user;
    if (authUser == null) {
      throw const AuthException('Supabase did not return a new user.');
    }

    // Hosted projects commonly require email confirmation. The profile trigger
    // creates the profile, but the app must wait for the user to confirm email.
    if (response.session == null) {
      return const StudyMateAuthResult(emailConfirmationRequired: true);
    }

    final profile = await _loadProfile(authUser.id);
    final active = profile['is_active'] ?? profile['isActive'] ?? true;
    if (active != true) {
      await _client.auth.signOut();
      return const StudyMateAuthResult(approvalPending: true);
    }

    return StudyMateAuthResult(
      user: _toUserModel(profile, authUser.id, authUser.email ?? email),
    );
  }

  Future<UserModel?> restoreSession() async {
    final authUser = _client.auth.currentUser;
    if (authUser == null) return null;

    try {
      final profile = await _loadProfile(authUser.id);
      final active = profile['is_active'] ?? profile['isActive'] ?? true;
      if (active != true) {
        await _client.auth.signOut();
        return null;
      }
      return _toUserModel(profile, authUser.id, authUser.email ?? '');
    } catch (_) {
      await _client.auth.signOut();
      return null;
    }
  }

  Future<void> sendPasswordReset(String email) async {
    await _client.auth.resetPasswordForEmail(email.trim().toLowerCase());
  }

  Future<void> signOut() => _client.auth.signOut();

  Future<Map<String, dynamic>> _loadProfile(String userId) async {
    final row = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (row == null) {
      throw const AuthException(
        'Your profile has not been created yet. Please contact the administrator.',
      );
    }
    return Map<String, dynamic>.from(row);
  }

  UserModel _toUserModel(
    Map<String, dynamic> row,
    String id,
    String fallbackEmail,
  ) {
    return UserModel(
      id: id,
      name: (row['name'] ?? 'StudyMate User').toString(),
      email: (row['email'] ?? fallbackEmail).toString(),
      role: (row['role'] ?? 'student').toString().toLowerCase(),
      department: row['department']?.toString(),
      semester: int.tryParse(row['semester']?.toString() ?? ''),
      section: row['section']?.toString(),
      subject: row['subject']?.toString(),
    );
  }
}

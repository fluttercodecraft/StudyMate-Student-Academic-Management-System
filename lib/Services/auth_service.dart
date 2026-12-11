import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_mate/core/services/supabase_service.dart';

class AuthService {
  final SupabaseClient _client = SupabaseService.client;

  User? get currentUser => _client.auth.currentUser;
  String? get currentUserId => _client.auth.currentUser?.id;
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  /// Roles a person may pick for themselves at sign-up. Administrator is never
  /// self-assignable; the database enforces this too, this just avoids sending it.
  static const Set<String> _selfServiceRoles = {'student', 'teacher'};

  /// Profile fields a user may change on their own profile.
  static const Set<String> _editableProfileFields = {
    'name',
    'department',
    'semester',
    'section',
    'subject',
    'profile_image_url',
    'profileImageUrl',
    'fcm_token',
    'fcmToken',
  };

  /// Sign up with email, password, and metadata
  Future<Map<String, dynamic>> signUp({
    required String email,
    required String password,
    required String fullName,
    required String role,
    String? department,
    String? semester,
    String? section,
    String? subject,
  }) async {
    final safeRole =
        _selfServiceRoles.contains(role.toLowerCase()) ? role.toLowerCase() : 'student';
    try {
      final AuthResponse response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {
          'name': fullName,
          'role': safeRole,
          'department': department,
          'semester': semester,
          'section': section,
          'subject': subject,
        },
      );

      final user = response.user;
      if (user == null) {
        return {
          'success': false,
          'error': 'Registration failed. Please try again.',
        };
      }

      // The profile row is created by the database trigger handle_new_user(),
      // which decides the role on the server. The client never writes it.

      return {
        'success': true,
        'user': user,
        'role': safeRole,
        'pendingApproval': safeRole == 'teacher',
      };
    } on AuthException {
      return {
        'success': false,
        'error': 'Unable to complete the request. Please check your details and try again.',
      };
    } catch (e) {
      debugPrint('Sign up failed: ${e.runtimeType}');
      return {
        'success': false,
        'error': 'Registration failed. Please try again.',
      };
    }
  }

  /// Sign in with email and password
  Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final AuthResponse response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );

      final user = response.user;
      if (user == null) {
        return {
          'success': false,
          'error': 'User not found. Please try again.',
        };
      }

      // Fetch user profile from public.profiles
      final profile = await _client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      // Fail closed: a valid Auth session without its server-created profile
      // must never be treated as a student or routed into the application.
      if (profile == null) {
        await _client.auth.signOut();
        return {
          'success': false,
          'error': 'Your account profile is not ready. Please contact support.',
        };
      }

      final isActive =
          (profile['is_active'] ?? profile['isActive'] ?? false) == true;
      if (!isActive) {
        await _client.auth.signOut();
        return {
          'success': false,
          'error': 'Your account is not active yet. Please wait for an administrator to approve it.',
        };
      }

      final role = profile['role']?.toString().toLowerCase();
      const allowedRoles = {'student', 'teacher', 'administrator', 'admin'};
      if (role == null || !allowedRoles.contains(role)) {
        await _client.auth.signOut();
        return {
          'success': false,
          'error': 'Your account role is invalid. Please contact support.',
        };
      }

      return {
        'success': true,
        'user': user,
        'role': role,
        'userData': profile,
      };
    } on AuthException {
      return {
        'success': false,
        'error': 'Unable to sign in. Please check your credentials and try again.',
      };
    } catch (e) {
      debugPrint('Sign in failed: ${e.runtimeType}');
      return {
        'success': false,
        'error': 'Unable to sign in. Please try again.',
      };
    }
  }

  /// Sign out and let failures reach the caller.
  ///
  /// Callers must not clear local user state or navigate away unless Supabase
  /// confirms that the remote session was signed out.
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Send password reset email
  Future<Map<String, dynamic>> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email);
      return {
        'success': true,
        'message': 'Password reset instructions have been sent to your email.',
      };
    } on AuthException {
      return {
        'success': false,
        'error': 'Unable to send password reset email. Please try again.',
      };
    } catch (e) {
      debugPrint('Password reset failed: ${e.runtimeType}');
      return {
        'success': false,
        'error': 'Unable to send password reset email. Please try again.',
      };
    }
  }

  /// Get current user profile
  Future<Map<String, dynamic>?> getCurrentUserProfile() async {
    final uid = currentUserId;
    if (uid == null) return null;
    try {
      final data = await _client
          .from('profiles')
          .select()
          .eq('id', uid)
          .maybeSingle();
      return data;
    } catch (e) {
      debugPrint('Error getting profile: ${e.runtimeType}');
      return null;
    }
  }

  /// Update user profile
  Future<bool> updateProfile(Map<String, dynamic> data) async {
    final uid = currentUserId;
    if (uid == null) return false;
    // Only whitelisted fields are sent; role, status and email can never be set from the app.
    final safe = {
      for (final entry in data.entries)
        if (_editableProfileFields.contains(entry.key)) entry.key: entry.value,
    };
    if (safe.isEmpty) return false;
    try {
      await _client.from('profiles').update({
        ...safe,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', uid);
      return true;
    } catch (e) {
      debugPrint('Error updating profile: ${e.runtimeType}');
      return false;
    }
  }
}


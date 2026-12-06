import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:study_mate/core/services/supabase_service.dart';

class AuthService {
  final SupabaseClient _client = SupabaseService.client;

  User? get currentUser => _client.auth.currentUser;
  String? get currentUserId => _client.auth.currentUser?.id;
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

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
    try {
      final AuthResponse response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {
          'name': fullName,
          'role': role,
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

      // Ensure profile row exists in public.profiles
      await _client.from('profiles').upsert({
        'id': user.id,
        'name': fullName,
        'email': email,
        'role': role,
        'department': department,
        'semester': semester,
        'section': section,
        'subject': subject,
        'updated_at': DateTime.now().toIso8601String(),
      });

      return {
        'success': true,
        'user': user,
        'role': role,
      };
    } on AuthException catch (e) {
      return {
        'success': false,
        'error': e.message,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'An unexpected error occurred: $e',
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

      if (profile == null) {
        return {
          'success': true,
          'user': user,
          'role': 'student',
          'userData': {'id': user.id, 'email': user.email, 'role': 'student'},
        };
      }

      final role = profile['role']?.toString().toLowerCase() ?? 'student';

      return {
        'success': true,
        'user': user,
        'role': role,
        'userData': profile,
      };
    } on AuthException catch (e) {
      return {
        'success': false,
        'error': e.message,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'An error occurred during login: $e',
      };
    }
  }

  /// Sign out
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
    } catch (e) {
      debugPrint('Sign out error: $e');
    }
  }

  /// Send password reset email
  Future<Map<String, dynamic>> resetPassword(String email) async {
    try {
      await _client.auth.resetPasswordForEmail(email);
      return {
        'success': true,
        'message': 'Password reset instructions have been sent to your email.',
      };
    } on AuthException catch (e) {
      return {
        'success': false,
        'error': e.message,
      };
    } catch (e) {
      return {
        'success': false,
        'error': 'Unable to send password reset email: $e',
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
      debugPrint('Error getting profile: $e');
      return null;
    }
  }

  /// Update user profile
  Future<bool> updateProfile(Map<String, dynamic> data) async {
    final uid = currentUserId;
    if (uid == null) return false;
    try {
      await _client.from('profiles').update({
        ...data,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', uid);
      return true;
    } catch (e) {
      debugPrint('Error updating profile: $e');
      return false;
    }
  }
}


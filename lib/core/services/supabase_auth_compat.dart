import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

typedef FirebaseAuth = SupabaseAuthCompat;
typedef User = SupabaseUserCompat;
typedef UserCredential = SupabaseUserCredential;
typedef FirebaseAuthException = AuthException;

/// User wrapper matching Firebase User API
class SupabaseUserCompat {
  final User rawUser;

  SupabaseUserCompat(this.rawUser);

  String get uid => rawUser.id;
  String? get email => rawUser.email;
  String? get displayName =>
      rawUser.userMetadata?['name'] ?? rawUser.userMetadata?['full_name'];

  Future<void> updateDisplayName(String name) async {
    try {
      await SupabaseService.client.auth.updateUser(
        UserAttributes(data: {'name': name}),
      );
    } catch (e) {
      debugPrint('Error updating displayName: $e');
    }
  }

  Future<void> delete() async {
    await SupabaseService.client.auth.signOut();
  }
}

/// UserCredential wrapper
class SupabaseUserCredential {
  final SupabaseUserCompat? user;
  SupabaseUserCredential(this.user);
}

/// Compatibility class replacing FirebaseAuth
class SupabaseAuthCompat {
  SupabaseAuthCompat._();
  static final SupabaseAuthCompat instance = SupabaseAuthCompat._();

  SupabaseUserCompat? get currentUser {
    final u = SupabaseService.client.auth.currentUser;
    return u != null ? SupabaseUserCompat(u) : null;
  }

  Stream<SupabaseUserCompat?> authStateChanges() {
    return SupabaseService.client.auth.onAuthStateChange.map((event) {
      final u = event.session?.user;
      return u != null ? SupabaseUserCompat(u) : null;
    });
  }

  Future<SupabaseUserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final response = await SupabaseService.client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    if (response.user == null) {
      throw const AuthException('Invalid login credentials');
    }
    return SupabaseUserCredential(SupabaseUserCompat(response.user!));
  }

  Future<SupabaseUserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    final response = await SupabaseService.client.auth.signUp(
      email: email,
      password: password,
    );
    if (response.user == null) {
      throw const AuthException('Could not create user account');
    }
    return SupabaseUserCredential(SupabaseUserCompat(response.user!));
  }

  Future<void> sendPasswordResetEmail({required String email}) async {
    await SupabaseService.client.auth.resetPasswordForEmail(email);
  }

  Future<void> signOut() async {
    await SupabaseService.client.auth.signOut();
  }
}

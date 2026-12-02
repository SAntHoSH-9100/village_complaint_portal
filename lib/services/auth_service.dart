import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../main.dart';

/// Exception thrown for authentication errors with user-friendly error messages.
class AuthExceptionWithMessage implements Exception {
  final String message;
  AuthExceptionWithMessage(this.message);

  @override
  String toString() => message;
}

/// Centralized authentication service wrapping Supabase Auth API with initialization safety.
class AuthService {
  /// Returns whether Supabase client initialization completed successfully.
  static bool get isInitialized => isSupabaseInitialized;

  /// Returns the current authenticated Supabase user if available.
  static User? get currentUser {
    if (!isInitialized) return null;
    return Supabase.instance.client.auth.currentUser;
  }

  /// Returns the current active auth session.
  static Session? get currentSession {
    if (!isInitialized) return null;
    return Supabase.instance.client.auth.currentSession;
  }

  /// Returns the auth state changes stream.
  static Stream<AuthState>? get authStateChanges {
    if (!isInitialized) return null;
    return Supabase.instance.client.auth.onAuthStateChange;
  }

  /// Registers a new user with email and password.
  static Future<AuthResponse> signUp({
    required String email,
    required String password,
  }) async {
    _ensureInitialized();
    try {
      final response = await Supabase.instance.client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      return response;
    } on AuthException catch (e) {
      throw AuthExceptionWithMessage(_parseAuthErrorMessage(e.message));
    } catch (e) {
      throw AuthExceptionWithMessage(
        'Sign up failed. Please check network connection.',
      );
    }
  }

  /// Verifies an email or recovery OTP token.
  static Future<AuthResponse> verifyOtp({
    required String email,
    required String token,
    required OtpType type,
  }) async {
    _ensureInitialized();
    try {
      final response = await Supabase.instance.client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: type,
      );
      return response;
    } on AuthException catch (e) {
      throw AuthExceptionWithMessage(_parseAuthErrorMessage(e.message));
    } catch (e) {
      throw AuthExceptionWithMessage(
        'OTP verification failed. Please try again.',
      );
    }
  }

  /// Resends an OTP verification code.
  static Future<void> resendOtp({
    required String email,
    required OtpType type,
  }) async {
    _ensureInitialized();
    try {
      if (type == OtpType.recovery) {
        await Supabase.instance.client.auth.resetPasswordForEmail(email.trim());
      } else {
        await Supabase.instance.client.auth.resend(
          email: email.trim(),
          type: type,
        );
      }
    } on AuthException catch (e) {
      throw AuthExceptionWithMessage(_parseAuthErrorMessage(e.message));
    } catch (e) {
      throw AuthExceptionWithMessage(
        'Resend failed. Please try again in a few moments.',
      );
    }
  }

  /// Signs in an existing user with email and password.
  static Future<AuthResponse> signInWithPassword({
    required String email,
    required String password,
  }) async {
    _ensureInitialized();
    try {
      final response = await Supabase.instance.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      return response;
    } on AuthException catch (e) {
      throw AuthExceptionWithMessage(_parseAuthErrorMessage(e.message));
    } catch (e) {
      throw AuthExceptionWithMessage(
        'Login failed. Please check your network connection.',
      );
    }
  }

  /// Sends a password recovery email.
  static Future<void> sendPasswordResetEmail({required String email}) async {
    _ensureInitialized();
    try {
      await Supabase.instance.client.auth.resetPasswordForEmail(email.trim());
    } on AuthException catch (e) {
      throw AuthExceptionWithMessage(_parseAuthErrorMessage(e.message));
    } catch (e) {
      throw AuthExceptionWithMessage(
        'Failed to send reset email. Please try again.',
      );
    }
  }

  /// Updates password for the current authenticated or recovery user.
  static Future<UserResponse> updatePassword({
    required String newPassword,
  }) async {
    _ensureInitialized();
    try {
      final response = await Supabase.instance.client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      return response;
    } on AuthException catch (e) {
      throw AuthExceptionWithMessage(_parseAuthErrorMessage(e.message));
    } catch (e) {
      throw AuthExceptionWithMessage(
        'Failed to update password. Please try again.',
      );
    }
  }

  /// Signs out the current user.
  static Future<void> signOut() async {
    if (!isInitialized) return;
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {}
  }

  static void _ensureInitialized() {
    if (!isInitialized) {
      throw AuthExceptionWithMessage(
        'Supabase authentication is not active. Please start the app with build parameter --dart-define=SUPABASE_PUBLISHABLE_KEY=...',
      );
    }
  }

  static String _parseAuthErrorMessage(String rawMessage) {
    final lower = rawMessage.toLowerCase();
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return 'Incorrect email or password. Please try again.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Your email address is not verified yet. Please enter the OTP sent to your email.';
    }
    if (lower.contains('user already registered') ||
        lower.contains('already exists')) {
      return 'An account with this email already exists. Please sign in.';
    }
    if (lower.contains('token has expired') || lower.contains('otp_expired')) {
      return 'The OTP code has expired. Please request a new code.';
    }
    if (lower.contains('invalid token') || lower.contains('otp_disabled')) {
      return 'Invalid OTP code. Please check the code and try again.';
    }
    return rawMessage;
  }
}

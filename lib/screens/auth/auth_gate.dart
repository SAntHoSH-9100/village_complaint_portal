import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../services/auth_service.dart';
import 'login_screen.dart';

class AuthGate extends StatefulWidget {
  final Widget child;

  const AuthGate({super.key, required this.child});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<AuthState>? _authSubscription;
  bool _isAuthStreamActive = false;

  @override
  void initState() {
    super.initState();
    _initAuthStream();
  }

  void _initAuthStream() {
    if (AuthService.isInitialized) {
      final stream = AuthService.authStateChanges;
      if (stream != null) {
        _isAuthStreamActive = true;
        _authSubscription = stream.listen(
          (data) {
            if (!mounted) return;
            setState(() {});
          },
          onError: (error) {
            debugPrint('AuthGate stream error: $error');
          },
        );
      }
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // If Supabase is uninitialized (e.g. offline sandbox without keys), render app directly
    if (!AuthService.isInitialized || !_isAuthStreamActive) {
      return widget.child;
    }

    // If active Supabase session exists, render authenticated app shell
    final session = AuthService.currentSession;
    if (session != null) {
      return widget.child;
    }

    // Otherwise render LoginScreen
    return const LoginScreen();
  }
}

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/constants/app_colors.dart';
import 'screens/auth/auth_gate.dart';
import 'screens/main_navigation_screen.dart';

// Supabase Environment Configuration
const String _supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://vityzvrprfqosziltbkg.supabase.co',
);

const String _supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
);

/// Indicates whether Supabase client initialization completed successfully.
bool isSupabaseInitialized = false;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (_supabasePublishableKey.isNotEmpty) {
    try {
      await Supabase.initialize(
        url: _supabaseUrl,
        publishableKey: _supabasePublishableKey,
      );
      isSupabaseInitialized = true;
    } catch (e) {
      isSupabaseInitialized = false;
      debugPrint('Supabase initialization failed during startup.');
    }
  } else {
    isSupabaseInitialized = false;
    debugPrint(
      'Supabase client not initialized: SUPABASE_PUBLISHABLE_KEY environment variable not provided.',
    );
  }

  runApp(const VillageComplaintPortal());
}

class VillageComplaintPortal extends StatelessWidget {
  const VillageComplaintPortal({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,

      title: 'Village Complaint Portal',

      theme: ThemeData(
        useMaterial3: true,

        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
        ),

        fontFamily: 'Roboto',

        scaffoldBackgroundColor: AppColors.background,

        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
      ),

      home: const AuthGate(child: MainNavigationScreen()),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models/app_models.dart';
import 'services/supabase_service.dart';
import 'screens/login_screen.dart';
import 'screens/home_shell.dart';

// TODO: Ganti dengan URL & Publishable Key project Supabase kamu
const String supabaseUrl = 'https://fwbcghuwiniptzkgzatt.supabase.co';
const String supabasePublishableKey = 'sb_publishable_r7UDFE-vMEFM3kHS_kSsbA_D83ZzFpQ';

const Color kPrimaryBlue = Color(0xFF1D4ED8);
const Color kAccentTeal = Color(0xFF0F766E);
const Color kSuccessGreen = Color(0xFF059669);
const Color kWarnAmber = Color(0xFFD97706);
const Color kDangerRed = Color(0xFFDC2626);
const Color kSurfaceSlate = Color(0xFFF8FAFC);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  );
  runApp(const MagangFlowApp());
}

class MagangFlowApp extends StatelessWidget {
  const MagangFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MagangFlow',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: kPrimaryBlue,
        scaffoldBackgroundColor: kSurfaceSlate,
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
      ),
      home: const _AuthGate(),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: SupabaseService.instance.client.auth.onAuthStateChange,
      builder: (context, _) {
        final session = SupabaseService.instance.client.auth.currentSession;
        if (session == null) return const LoginScreen();

        return FutureBuilder<UserProfile?>(
          future: SupabaseService.instance.fetchMyProfile(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: CircularProgressIndicator()));
            }
            if (snap.hasError) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Error profil:\n${snap.error}', textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => SupabaseService.instance.signOut(),
                          child: const Text('Keluar'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            final profile = snap.data;
            if (profile == null) {
              return Scaffold(
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Baris profil belum ada di tabel public.profiles.'),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => SupabaseService.instance.signOut(),
                          child: const Text('Keluar'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            return HomeShell(profile: profile);
          },
        );
      },
    );
  }
}

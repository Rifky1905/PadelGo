import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import 'models/user.dart';
import 'providers/admin_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/booking_provider.dart';
import 'providers/court_provider.dart';
import 'services/supabase_service.dart';
import 'utils/app_theme.dart';
import 'utils/constants.dart';
import 'views/admin/admin_navigation.dart';
import 'views/auth/reset_password_screen.dart';
import 'views/landing/landing_page.dart';
import 'views/splash_screen.dart';
import 'views/user/main_navigation.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Inisialisasi Supabase — app berjalan 100% live backend.
  // Timeout + try/catch: bila init gagal/hang di suatu platform,
  // app tetap jalan (landing tampil, data kosong) alih-alih
  // layar putih selamanya.
  try {
    await SupabaseService.init().timeout(const Duration(seconds: 15));
  } catch (e) {
    // Simpan error agar bisa ditampilkan di UI (login) —
    // membantu diagnosa koneksi database di Android.
    SupabaseService.initError = e.toString();
    debugPrint('Supabase init gagal: $e');
  }
  runApp(const PadelGoApp());
}

class PadelGoApp extends StatelessWidget {
  const PadelGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
            create: (_) => AuthProvider()..tryRestoreSession()),
        ChangeNotifierProvider(create: (_) => CourtProvider()..loadCourts()),
        ChangeNotifierProvider(create: (_) => BookingProvider()),
        ChangeNotifierProvider(create: (_) => AdminProvider()),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const _RootGate(),
      ),
    );
  }
}

/// Root gate — menampilkan SplashScreen ~2.5 detik saat app dibuka,
/// lalu beralih ke AuthGate (landing / login / dashboard).
class _RootGate extends StatefulWidget {
  const _RootGate();

  @override
  State<_RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<_RootGate> {
  bool _splashDone = false;

  @override
  Widget build(BuildContext context) {
    if (_splashDone) return const AuthGate();
    return SplashScreen(onDone: () => setState(() => _splashDone = true));
  }
}

/// Menentukan halaman awal berdasar state auth & role:
/// - belum login  -> LandingPage
/// - role admin   -> AdminNavigation
/// - role user    -> MainNavigation
/// Juga menangkap event `passwordRecovery` — saat user membuka link
/// reset password dari email, tampilkan ResetPasswordScreen.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<sb.AuthState>? _authSub;
  bool _passwordRecovery = false;

  @override
  void initState() {
    super.initState();
    if (SupabaseService.isReady) {
      _authSub = SupabaseService.authStateChanges().listen((state) {
        if (state.event == sb.AuthChangeEvent.passwordRecovery &&
            mounted) {
          setState(() => _passwordRecovery = true);
        }
      });
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    // Sedang memulihkan sesi Supabase — tampilkan loading sebentar.
    if (auth.restoring) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_passwordRecovery) {
      return ResetPasswordScreen(
        onDone: () => setState(() => _passwordRecovery = false),
      );
    }
    if (!auth.isLoggedIn) return const LandingPage();
    return auth.user!.role == AppRole.admin
        ? const AdminNavigation()
        : const MainNavigation();
  }
}

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'loginpage.dart';
import 'homepage.dart';
import 'adminpage.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;

    return StreamBuilder<AuthState>(
      stream: supabase.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = supabase.auth.currentSession;

        // belum login
        if (session == null) {
          return const LoginPage();
        }

        // wis login → cek role
        return FutureBuilder(
          future: supabase
              .from('profiles') // ✅ BENER
              .select('role')
              .eq('userid', session.user.id)
              .single(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (!snap.hasData) {
              return const HomePage();
            }

            final data = snap.data as Map<String, dynamic>;
            final role = (data['role'] ?? '').toString().toLowerCase();

            debugPrint('LOGIN ROLE = $role');

            if (role == 'admin') {
              return const AdminPage();
            }

            return const HomePage(); // kasir / petugas
          },
        );
      },
    );
  }
}

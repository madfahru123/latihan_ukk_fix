import 'package:flutter/material.dart';
import 'package:latihan_ukk/auth_gate.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'splash_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: "https://drrqwqoigujodnetbzyp.supabase.co",
    anonKey: 'sb_publishable_yD1uoial0yERHaIEPiXkfw_ABWDbPgQ',
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: SplashPage(),
    );
  }
}

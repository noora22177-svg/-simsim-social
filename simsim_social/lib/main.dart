import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';

const Color simsimPurple = Color(0xFF8B35F5);
const Color simsimPink = Color(0xFFE52BAA);
const Color simsimBlack = Color(0xFF08070D);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');
  final configured = supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
  if (configured) {
    await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
  runApp(SimsimApp(backendConfigured: configured));
}

class SimsimApp extends StatelessWidget {
  const SimsimApp({super.key, required this.backendConfigured});
  final bool backendConfigured;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'سمسم',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: simsimBlack,
        colorScheme: ColorScheme.fromSeed(
          seedColor: simsimPurple,
          brightness: Brightness.dark,
          surface: const Color(0xFF15121D),
        ),
        fontFamily: 'Roboto',
        useMaterial3: true,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF17141F),
          hintStyle: const TextStyle(color: Colors.white54),
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: Color(0xFF393044)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: const BorderSide(color: simsimPurple, width: 1.5),
          ),
        ),
      ),
      home: AuthScreen(backendConfigured: backendConfigured),
      routes: {'/home': (_) => MainShell(backendConfigured: backendConfigured)},
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  await _enterFullscreen();

  runApp(const SugarDashApp());
}

Future<void> _enterFullscreen() {
  return SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive, overlays: []);
}

class SugarDashApp extends StatefulWidget {
  const SugarDashApp({super.key});

  @override
  State<SugarDashApp> createState() => _SugarDashAppState();
}

class _SugarDashAppState extends State<SugarDashApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _enterFullscreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SugarDash',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0A0614),
        colorScheme: ThemeData.dark().colorScheme.copyWith(
              primary: const Color(0xFF7B4FFF),
              secondary: const Color(0xFF00F5FF),
              surface: const Color(0xFF1A1433),
            ),
        textTheme: ThemeData.dark().textTheme.apply(
              bodyColor: Colors.white,
              displayColor: Colors.white,
            ),
      ),
      builder: (context, child) {
        final mediaQuery = MediaQuery.of(context);
        return MediaQuery(
          data: mediaQuery.copyWith(textScaler: const TextScaler.linear(1.0)),
          child: child!,
        );
      },
      home: const LoginScreen(),
    );
  }
}

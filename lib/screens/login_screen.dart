import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../services/libre_link_service.dart';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  LibreRegion _region = LibreRegion.ap;
  bool _loading = false;
  String? _error;

  static const _storage = FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _restoreSavedEmail();
  }

  Future<void> _restoreSavedEmail() async {
    final savedEmail = await _storage.read(key: 'libre_email');
    if (savedEmail != null) {
      setState(() => _emailController.text = savedEmail);
    }
  }

  Future<void> _submit() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    final service = LibreLinkService(region: _region);

    try {
      await service.login(_emailController.text.trim(), _passwordController.text);
      await _storage.write(key: 'libre_email', value: _emailController.text.trim());

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => DashboardScreen(service: service)),
      );
    } catch (e) {
      String errorMessage = 'Login failed. Please check your email and password.';

      if (e.toString().contains('Wrong region')) {
        errorMessage = 'Wrong region selected. Try changing the region and login again.';
      } else if (e.toString().contains('Terms of Use') || e.toString().contains('Privacy Policy')) {
        errorMessage = 'Please open the official LibreLinkUp app once to accept the latest terms.';
      } else if (e.toString().contains('verifyEmail')) {
        errorMessage = 'Please verify your email address before logging in.';
      } else if (e.toString().contains('HTTP 401') || e.toString().contains('authTicket')) {
        errorMessage = 'Incorrect email or password. Please try again.';
      } else if (e.toString().contains('No connected sensors')) {
        errorMessage = 'No sensor connected to this account.';
      }

      if (!mounted) return;
      setState(() => _error = errorMessage);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0614),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.bloodtype_rounded, color: Color(0xFF7B4FFF), size: 72),
                const SizedBox(height: 16),
                ShaderMask(
                  shaderCallback: (bounds) => const LinearGradient(
                    colors: [Color(0xFF7B4FFF), Color(0xFF00F5FF)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ).createShader(bounds),
                  child: const Text(
                    'SugarDash',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Sign in with your LibreLinkUp account',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 32),
                _buildTextField(_emailController, 'Email', false),
                const SizedBox(height: 12),
                _buildTextField(_passwordController, 'Password', true),
                const SizedBox(height: 12),
                DropdownButtonFormField<LibreRegion>(
                  value: _region,
                  dropdownColor: const Color(0xFF1A1433),
                  style: const TextStyle(color: Colors.white),
                  decoration: _fieldDecoration('Region'),
                  items: LibreRegion.values
                      .map((r) => DropdownMenuItem(value: r, child: Text(r.name.toUpperCase())))
                      .toList(),
                  onChanged: (r) => setState(() => _region = r ?? LibreRegion.ap),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                    ),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: Colors.redAccent, fontSize: 13, height: 1.4),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF7B4FFF),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 8,
                  ),
                  child: _loading
                      ? const SizedBox(
                          height: 20, width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Sign in', style: TextStyle(fontSize: 16, color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _fieldDecoration(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white60),
        filled: true,
        fillColor: const Color(0xFF1A1433),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFF00F5FF), width: 2),
        ),
      );

  Widget _buildTextField(TextEditingController controller, String label, bool obscure) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white),
      decoration: _fieldDecoration(label),
    );
  }
}
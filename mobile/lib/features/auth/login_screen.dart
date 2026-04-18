import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../core/theme/app_theme.dart';
import '../core/constants.dart';
import '../core/services/cache_service.dart';
import 'dashboard/volunteer_home_screen.dart';

class LoginScreen extends StatefulWidget {
  final CacheService cache;
  const LoginScreen({super.key, required this.cache});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading = false;
  String? _error;

  Future<void> _login() async {
    setState(() { _loading = true; _error = null; });
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.backendHost}/api/v1/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': _emailCtrl.text.trim(), 'password': _passwordCtrl.text}),
      );
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body);
        await widget.cache.saveToken(body['access_token']);
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => VolunteerHomeScreen(
                token: body['access_token'],
                volunteerId: body['volunteer_id'],
                cache: widget.cache,
              ),
            ),
          );
        }
      } else {
        setState(() => _error = 'Invalid credentials');
      }
    } catch (e) {
      setState(() => _error = 'Connection failed. Check network.');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('RESO', style: TextStyle(color: AppColors.primary,   fontSize: 36, fontWeight: FontWeight.bold, letterSpacing: 4)),
              Text('ROUTE', style: TextStyle(color: AppColors.secondary, fontSize: 36, fontWeight: FontWeight.bold, letterSpacing: 4)),
              const SizedBox(height: 8),
              Text('Field Operations Terminal', style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
              const SizedBox(height: 48),

              _buildField(_emailCtrl,    'Email',    TextInputType.emailAddress),
              const SizedBox(height: 16),
              _buildField(_passwordCtrl, 'Password', TextInputType.text, obscure: true),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppColors.critical, fontSize: 13)),
              ],
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _loading ? null : _login,
                child: _loading
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.background))
                    : const Text('SIGN IN'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, TextInputType type, {bool obscure = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: AppColors.textSecondary),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.primary, width: 1.5)),
      ),
    );
  }
}

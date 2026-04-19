import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../../core/theme/app_theme.dart';
import '../../core/constants.dart';
import '../../core/services/cache_service.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final CacheService cache;
  const ForgotPasswordScreen({super.key, required this.cache});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  int _step = 1;
  String _token = '';

  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      setState(() => _error = 'Please enter your email');
      return;
    }

    setState(() { _loading = true; _error = null; });
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.webHost}/api/auth/forgot-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email}),
      );
      final body = jsonDecode(res.body);
      
      if (res.statusCode != 200) {
        setState(() => _error = body['error'] ?? 'Failed to send OTP');
        return;
      }

      setState(() {
        _token = body['token'];
        _step = 2;
      });
    } catch (_) {
      setState(() => _error = 'Network error. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    final otp = _otpCtrl.text.trim();
    final pass = _passwordCtrl.text;
    final conf = _confirmCtrl.text;

    if (otp.isEmpty || pass.isEmpty || conf.isEmpty) {
      setState(() => _error = 'Please fill all fields');
      return;
    }
    if (pass != conf) {
      setState(() => _error = 'Passwords do not match');
      return;
    }
    if (pass.length < 8) {
      setState(() => _error = 'Password must be at least 8 characters');
      return;
    }

    setState(() { _loading = true; _error = null; });
    try {
      final res = await http.post(
        Uri.parse('${AppConstants.webHost}/api/auth/reset-password'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': _token, 'otp': otp, 'new_password': pass}),
      );
      final body = jsonDecode(res.body);

      if (res.statusCode != 200) {
        setState(() => _error = body['error'] ?? 'Failed to update password');
        return;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password updated successfully! Please sign in.'), backgroundColor: AppColors.primary),
        );
        Navigator.pop(context);
      }
    } catch (_) {
      setState(() => _error = 'Network error. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('RESO',  style: TextStyle(color: AppColors.primary,   fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: 4, height: 1)),
              const Text('ROUTE', style: TextStyle(color: AppColors.secondary, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: 4, height: 1)),
              const SizedBox(height: 6),
              Text(
                _step == 1 ? 'Password Recovery' : 'Enter OTP & New Password',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 14, letterSpacing: 1)
              ),
              const SizedBox(height: 56),

              if (_step == 1) ...[
                _buildField(_emailCtrl, 'Email Address', TextInputType.emailAddress, Icons.email_outlined),
              ] else ...[
                Text('A 6-digit code has been sent to ${_emailCtrl.text}', style: const TextStyle(color: AppColors.primary, fontSize: 12)),
                const SizedBox(height: 24),
                _buildField(_otpCtrl, '6-Digit OTP', TextInputType.number, Icons.password, maxLength: 6),
                const SizedBox(height: 14),
                _buildField(_passwordCtrl, 'New Password', TextInputType.text, Icons.lock_outline, obscure: true),
                const SizedBox(height: 14),
                _buildField(_confirmCtrl, 'Confirm Password', TextInputType.text, Icons.lock_outline, obscure: true),
              ],

              if (_error != null) ...[
                const SizedBox(height: 12),
                Row(children: [
                  const Icon(Icons.error_outline, color: AppColors.critical, size: 14),
                  const SizedBox(width: 6),
                  Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.critical, fontSize: 12))),
                ]),
              ],
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _loading ? null : (_step == 1 ? _sendOtp : _resetPassword),
                child: _loading
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.background))
                    : Text(_step == 1 ? 'SEND OTP CODE' : 'UPDATE PASSWORD', style: const TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, TextInputType type, IconData icon, {bool obscure = false, int? maxLength}) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      obscureText: obscure,
      maxLength: maxLength,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        counterText: '',
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 20),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/cache_service.dart';
import '../../core/services/api_service.dart';
import '../../core/services/background_service.dart';
import '../dashboard/volunteer_home_screen.dart';
import 'package:geolocator/geolocator.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  final CacheService cache;
  const LoginScreen({super.key, required this.cache});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  late final ApiService _api = ApiService(widget.cache);
  final _emailCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _loading  = false;
  bool _obscure  = true;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final email    = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    if (email.isEmpty || password.isEmpty) {
      setState(() => _error = 'Please fill in all fields');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      final body = await _api.login(email, password);
      final token       = body['access_token'] as String;
      final volunteerId = body['volunteer_id'] as String;

      await widget.cache.saveToken(token);
      await widget.cache.saveVolunteerId(volunteerId);

      // ── FCM token registration ─────────────────────────────
      try {
        await FirebaseMessaging.instance.requestPermission();
        final fcmToken = await FirebaseMessaging.instance.getToken();
        if (fcmToken != null && volunteerId.isNotEmpty) {
          await _api.updateFcmToken(volunteerId, fcmToken);
          debugPrint('[FCM] Token registered: $fcmToken');
        }
      } catch (e) {
        debugPrint('[FCM] Token registration skipped: $e');
      }

      // ── Request Location Permissions ──────────────────────────
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        perm = await Geolocator.requestPermission();
        if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
          throw Exception('Location permission is strictly required for dispatch matching.');
        }
      }

      // ── Start background GPS ping ──────────────────────────
      try {
        await startBackgroundPing(volunteerId: volunteerId, token: token);
      } catch (e) {
        debugPrint('[BG] Background ping start failed: $e');
      }

      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(
          builder: (_) => VolunteerHomeScreen(
            token: token,
            volunteerId: volunteerId,
            cache: widget.cache,
          ),
        ));
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 40),
              // Logo
              const Text('RESO',  style: TextStyle(color: AppColors.primary,   fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: 4, height: 1)),
              const Text('ROUTE', style: TextStyle(color: AppColors.secondary, fontSize: 40, fontWeight: FontWeight.w900, letterSpacing: 4, height: 1)),
              const SizedBox(height: 6),
              const Text('Field Operations Terminal',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14, letterSpacing: 1)),
              const SizedBox(height: 56),

              // Fields
              _buildField(_emailCtrl, 'Email', TextInputType.emailAddress, Icons.email_outlined),
              const SizedBox(height: 14),
              _buildField(_passwordCtrl, 'Password', TextInputType.text, Icons.lock_outline, obscure: true),

              // Error
              if (_error != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.critical, size: 14),
                    const SizedBox(width: 6),
                    Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.critical, fontSize: 12))),
                  ],
                ),
              ],
              
              // Forgot Password link
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _loading ? null : () => Navigator.push(
                    context, MaterialPageRoute(builder: (_) => ForgotPasswordScreen(cache: widget.cache))),
                  child: const Text('Forgot Password?', style: TextStyle(color: AppColors.secondary, fontSize: 12)),
                ),
              ),
              const SizedBox(height: 16),

              // Sign in button
              ElevatedButton(
                onPressed: _loading ? null : _login,
                child: _loading
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.background))
                    : const Text('SIGN IN', style: TextStyle(letterSpacing: 2.5, fontWeight: FontWeight.bold)),
              ),

              const SizedBox(height: 20),

              // Divider
              Row(children: [
                const Expanded(child: Divider(color: Color(0xFF2A3441))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('OR', style: TextStyle(color: AppColors.textSecondary.withValues(alpha: 0.5), fontSize: 11)),
                ),
                const Expanded(child: Divider(color: Color(0xFF2A3441))),
              ]),
              const SizedBox(height: 20),

              // Register link
              OutlinedButton(
                onPressed: _loading ? null : () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => RegisterScreen(cache: widget.cache))),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.secondary,
                  side: BorderSide(color: AppColors.secondary.withValues(alpha: 0.4)),
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('CREATE ACCOUNT', style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildField(
    TextEditingController ctrl,
    String label,
    TextInputType type,
    IconData icon, {
    bool obscure = false,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      obscureText: obscure && _obscure,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 20),
        suffixIcon: obscure
            ? IconButton(
                icon: Icon(
                  _obscure ? Icons.visibility_off : Icons.visibility,
                  color: AppColors.textSecondary, size: 18,
                ),
                onPressed: () => setState(() => _obscure = !_obscure),
              )
            : null,
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}

// ── Register Screen ────────────────────────────────────────
class RegisterScreen extends StatefulWidget {
  final CacheService cache;
  const RegisterScreen({super.key, required this.cache});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  late final ApiService _api = ApiService(widget.cache);
  final _nameCtrl     = TextEditingController();
  final _emailCtrl    = TextEditingController();
  final _phoneCtrl    = TextEditingController();
  final _passwordCtrl = TextEditingController();

  final List<String> _allSkills = ['medical', 'rescue', 'logistics', 'driving', 'counseling', 'communication', 'heavy_lifting'];
  final Set<String> _selectedSkills = {};

  bool _loading = false;
  String? _error;

  Future<void> _register() async {
    if (_nameCtrl.text.isEmpty || _emailCtrl.text.isEmpty || _passwordCtrl.text.isEmpty) {
      setState(() => _error = 'Please fill in all required fields');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await _api.register(
        name: _nameCtrl.text.trim(),
        email: _emailCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        password: _passwordCtrl.text,
        skills: _selectedSkills.toList(),
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account created! Please sign in.'), backgroundColor: Color(0xFF1F2833)),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        title: const Text('Create Account', style: TextStyle(color: Colors.white, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(_nameCtrl,     'Full Name',    TextInputType.name,          Icons.person_outline),
              const SizedBox(height: 12),
              _field(_emailCtrl,    'Email',        TextInputType.emailAddress,  Icons.email_outlined),
              const SizedBox(height: 12),
              _field(_phoneCtrl,    'Phone',        TextInputType.phone,         Icons.phone_outlined),
              const SizedBox(height: 12),
              _field(_passwordCtrl, 'Password',     TextInputType.text,          Icons.lock_outline, obscure: true),
              const SizedBox(height: 24),

              const Text('SKILLS', style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 2.5)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8, runSpacing: 8,
                children: _allSkills.map((s) {
                  final sel = _selectedSkills.contains(s);
                  return GestureDetector(
                    onTap: () => setState(() => sel ? _selectedSkills.remove(s) : _selectedSkills.add(s)),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: sel ? AppColors.primary.withValues(alpha: 0.2) : AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: sel ? AppColors.primary : Colors.white12,
                        ),
                      ),
                      child: Text(s, style: TextStyle(
                        color: sel ? AppColors.primary : AppColors.textSecondary,
                        fontSize: 12, fontWeight: sel ? FontWeight.w600 : FontWeight.normal,
                      )),
                    ),
                  );
                }).toList(),
              ),

              if (_error != null) ...[
                const SizedBox(height: 16),
                Row(children: [
                  const Icon(Icons.error_outline, color: AppColors.critical, size: 14),
                  const SizedBox(width: 6),
                  Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.critical, fontSize: 12))),
                ]),
              ],
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: _loading ? null : _register,
                child: _loading
                    ? const SizedBox(width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.background))
                    : const Text('CREATE ACCOUNT', style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController ctrl, String label, TextInputType type, IconData icon, {bool obscure = false}) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
      obscureText: obscure,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 20),
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
    );
  }
}

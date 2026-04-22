import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/api_service.dart';
import '../../core/services/cache_service.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> volunteerData;
  final ApiService api;
  final CacheService cache;

  const EditProfileScreen({
    super.key,
    required this.volunteerData,
    required this.api,
    required this.cache,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;

  final List<String> _allSkills = ['medical', 'rescue', 'logistics', 'driving', 'counseling', 'communication', 'heavy_lifting'];
  late Set<String> _selectedSkills;

  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.volunteerData['name'] as String? ?? '');
    _phoneCtrl = TextEditingController(text: widget.volunteerData['phone'] as String? ?? '');
    final currentSkills = (widget.volunteerData['skills'] as List?)?.cast<String>() ?? [];
    _selectedSkills = currentSkills.toSet();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.isEmpty || _phoneCtrl.text.isEmpty) {
      setState(() => _error = 'Name and Phone cannot be blank');
      return;
    }

    setState(() { _loading = true; _error = null; });
    try {
      final volId = widget.cache.getVolunteerId();
      if (volId == null) throw Exception('No volunteer ID cached');

      final updateData = {
        'name': _nameCtrl.text.trim(),
        'phone': _phoneCtrl.text.trim(),
        'skills': _selectedSkills.toList(),
      };

      await widget.api.updateVolunteer(volId, updateData);

      // Mutate the passed map so the previous screen updates instantly without re-fetching
      widget.volunteerData['name'] = updateData['name'];
      widget.volunteerData['phone'] = updateData['phone'];
      widget.volunteerData['skills'] = updateData['skills'];

      if (mounted) {
        Navigator.pop(context, true); // Return true to signal an update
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
        title: const Text('Edit Profile', style: TextStyle(color: Colors.white, fontSize: 16)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
        actions: [
          TextButton(
            onPressed: _loading ? null : _saveProfile,
            child: _loading 
                ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary))
                : const Text('SAVE', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionLabel('PERSONAL INFO'),
            const SizedBox(height: 12),
            _buildField(_nameCtrl, 'Full Name', Icons.person_outline),
            const SizedBox(height: 12),
            _buildField(_phoneCtrl, 'Phone Number', Icons.phone_outlined, type: TextInputType.phone),
            
            const SizedBox(height: 32),
            const _SectionLabel('SKILLS'),
            const SizedBox(height: 12),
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
                      border: Border.all(color: sel ? AppColors.primary : Colors.white12),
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
              const SizedBox(height: 24),
              Row(children: [
                const Icon(Icons.error_outline, color: AppColors.critical, size: 14),
                const SizedBox(width: 6),
                Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.critical, fontSize: 12))),
              ]),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, IconData icon, {TextInputType type = TextInputType.text}) {
    return TextField(
      controller: ctrl,
      keyboardType: type,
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
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) {
    return Text(text,
      style: const TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 2.5, fontWeight: FontWeight.w600));
  }
}

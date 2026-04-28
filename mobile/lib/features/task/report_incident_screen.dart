import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/services/api_service.dart';
import '../../core/services/cache_service.dart';
import '../../core/services/location_service.dart';

class ReportIncidentScreen extends StatefulWidget {
  final ApiService api;
  final CacheService cache;
  final double currentLat;
  final double currentLng;

  const ReportIncidentScreen({
    super.key,
    required this.api,
    required this.cache,
    required this.currentLat,
    required this.currentLng,
  });

  @override
  State<ReportIncidentScreen> createState() => _ReportIncidentScreenState();
}

class _ReportIncidentScreenState extends State<ReportIncidentScreen> {
  final _formKey    = GlobalKey<FormState>();
  final _descCtrl   = TextEditingController();
  final _otherCtrl  = TextEditingController();  // used when "Other" is selected

  String? _selectedType;
  bool _isOther    = false;
  bool _submitting = false;
  double _lat = 0, _lng = 0;

  static const _incidentTypes = [
    '🌡️  Heatstroke / Dehydration',
    '💊  Medical Emergency',
    '🩸  Severe Bleeding',
    '🧠  Unconscious Person',
    '🤕  Accident Injury',
    '🐍  Snake / Animal Bite',
    '🔥  Fire / Wildfire',
    '💨  Gas Leak',
    '⚡  Electrocution Risk',
    '☢️  Chemical Spill',
    '🏗️  Building Collapse',
    '🌉  Bridge / Road Damage',
    '⚡  Power Outage',
    '💧  Water Supply Failure',
    '🚗  Road Accident',
    '🚢  Boat / Water Accident',
    '🚂  Train Incident',
    '🌊  Flooding',
    '🌪️  Storm / Cyclone',
    '🏔️  Landslide',
    '🌍  Earthquake',
    '👶  Missing Child / Person',
    '🆘  Distress / Trapped Person',
    '🔫  Violence / Security Threat',
    '🐘  Wild Animal Sighting',
    '🛢️  Oil / Fuel Spill',
    '🌿  Environmental Damage',
    '🏚️  Structural Hazard',
    '📡  Communication Failure',
    '✈️  Aircraft Emergency',
    '🔧  Other (type below)',
  ];

  @override
  void initState() {
    super.initState();
    _lat = widget.currentLat;
    _lng = widget.currentLng;
    _refreshLocation();
  }

  Future<void> _refreshLocation() async {
    try {
      final svc = LocationService();
      final pos = await svc.startTracking().first;
      if (mounted) setState(() { _lat = pos.latitude; _lng = pos.longitude; });
      svc.dispose();
    } catch (_) {}
  }

  String get _finalTitle {
    if (_isOther) return _otherCtrl.text.trim();
    return _selectedType?.replaceAll(RegExp(r'^[\S]+\s+'), '') ?? '';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);
    try {
      final result = await widget.api.createTask(
        title: _finalTitle,
        description: _descCtrl.text.trim(),
        lat: _lat,
        lng: _lng,
      );
      // Save to local cache so home screen can show status
      if (mounted) {
        await widget.cache.saveReportedTask({
          'task_id': result['task_id'] as String? ?? '',
          'task_title': _finalTitle,
          'status': 'pending',
          'message': 'Waiting for AI to dispatch a volunteer…',
        });
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Incident reported — AI is dispatching help!'),
            backgroundColor: Color(0xFF00C853),
            duration: Duration(seconds: 4),
          ),
        );
        Navigator.pop(context, 'submitted');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e'), backgroundColor: AppColors.critical),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _otherCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'REPORT INCIDENT',
          style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 2),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── Incident Type Dropdown ──────────────────────────
              const Text('INCIDENT TYPE', style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedType,
                dropdownColor: const Color(0xFF1A1A2E),
                style: const TextStyle(color: Colors.white, fontSize: 14),
                icon: const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary),
                decoration: _inputDecoration('Select incident type…'),
                items: _incidentTypes.map((type) => DropdownMenuItem(
                  value: type,
                  child: Text(type, style: const TextStyle(color: Colors.white, fontSize: 13)),
                )).toList(),
                onChanged: (val) => setState(() {
                  _selectedType = val;
                  _isOther = val?.contains('Other') == true;
                }),
                validator: (_) => _selectedType == null ? 'Please select an incident type' : null,
              ),

              // ── "Other" text field — only shown if Other selected ──
              if (_isOther) ...[
                const SizedBox(height: 14),
                const Text('DESCRIBE THE INCIDENT TYPE', style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _otherCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration('e.g. Stampede near market, Drowning at river…'),
                  validator: (v) => (_isOther && (v == null || v.trim().isEmpty))
                      ? 'Please describe the incident type'
                      : null,
                ),
              ],

              const SizedBox(height: 16),

              // ── Description ──────────────────────────────────────
              const Text('WHAT IS HAPPENING?', style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descCtrl,
                style: const TextStyle(color: Colors.white),
                maxLines: 5,
                decoration: _inputDecoration(
                  'Describe what you see — number of people, severity, visible injuries, any hazards nearby…',
                ),
                validator: (v) => (v == null || v.trim().length < 15)
                    ? 'Please describe in at least 15 characters'
                    : null,
              ),

              const SizedBox(height: 20),

              // ── Location ─────────────────────────────────────────
              const Text('YOUR LOCATION', style: TextStyle(color: AppColors.textSecondary, fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Row(
                  children: [
                    Icon(
                      _lat == 0 ? Icons.location_searching : Icons.location_on,
                      color: _lat == 0 ? AppColors.textSecondary : AppColors.secondary,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _lat == 0
                            ? 'Acquiring GPS…'
                            : '${_lat.toStringAsFixed(5)}, ${_lng.toStringAsFixed(5)}',
                        style: TextStyle(
                          color: _lat == 0 ? AppColors.textSecondary : Colors.white,
                          fontSize: 13, fontFamily: 'monospace',
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _refreshLocation,
                      child: const Text('REFRESH', style: TextStyle(color: AppColors.primary, fontSize: 11, letterSpacing: 1)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // ── Info note ────────────────────────────────────────
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: AppColors.warning, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'The AI will triage this report and dispatch the nearest available volunteer. You will NOT be dispatched to your own report.',
                        style: TextStyle(color: AppColors.warning, fontSize: 11, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── Submit ───────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: _submitting
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.background))
                      : const Icon(Icons.send, color: AppColors.background, size: 18),
                  label: Text(
                    _submitting ? 'SUBMITTING…' : 'REPORT INCIDENT',
                    style: const TextStyle(color: AppColors.background, fontWeight: FontWeight.bold, letterSpacing: 2, fontSize: 14),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.critical,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: AppColors.textSecondary.withValues(alpha: 0.6), fontSize: 13),
    filled: true,
    fillColor: AppColors.surface,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
    errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.critical)),
    focusedErrorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.critical, width: 1.5)),
  );
}

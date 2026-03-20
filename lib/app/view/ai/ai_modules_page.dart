import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../../data/repositories/shipment_repository.dart';
import '../../data/services/ai_module_service.dart';

enum AIModuleType {
  ocr,
  consistency,
  translation,
  borderDelay,
  behavior,
  offline,
  unification,
  chatbot,
}

class AIModulesPage extends StatelessWidget {
  const AIModulesPage({super.key});

  @override
  Widget build(BuildContext context) {
    const modules = <_ModuleMeta>[
      _ModuleMeta(AIModuleType.ocr, 'OCR + AI', 'Digitize paper documents and extract key fields.', Icons.document_scanner_outlined),
      _ModuleMeta(AIModuleType.consistency, 'Data Consistency Check', 'Compare documents and database payload for mismatch.', Icons.rule_folder_outlined),
      _ModuleMeta(AIModuleType.translation, 'Machine Translation + Terminology', 'Translate with logistics terminology.', Icons.translate_outlined),
      _ModuleMeta(AIModuleType.borderDelay, 'Border Delay Prediction', 'Predict delays from current shipment flow.', Icons.timeline_outlined),
      _ModuleMeta(AIModuleType.behavior, 'User Behavior Analysis', 'Analyze interactions and optimize UX.', Icons.psychology_alt_outlined),
      _ModuleMeta(AIModuleType.offline, 'Offline-first Mode', 'Queue operations offline and sync later.', Icons.cloud_off_outlined),
      _ModuleMeta(AIModuleType.unification, 'Data Unification', 'Merge exporting/importing records into one view.', Icons.hub_outlined),
      _ModuleMeta(AIModuleType.chatbot, 'Real-time Chat Bot', 'Assistant for electronics/logistics/customs questions.', Icons.chat_bubble_outline),
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('AI Operations Center')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0D6EFD), Color(0xFF2C89FF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('AI Modules', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22)),
                SizedBox(height: 6),
                Text(
                  'Supports exporters, importers, logistics companies, customs, and government authorities.',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          ...modules.map(
            (module) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => _AIModuleDetailsPage(module: module)),
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(module.icon, color: AppColors.primary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(module.title, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                            const SizedBox(height: 4),
                            Text(module.subtitle, style: const TextStyle(color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: AppColors.textMuted),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AIModuleDetailsPage extends StatefulWidget {
  final _ModuleMeta module;
  const _AIModuleDetailsPage({required this.module});

  @override
  State<_AIModuleDetailsPage> createState() => _AIModuleDetailsPageState();
}

class _AIModuleDetailsPageState extends State<_AIModuleDetailsPage> {
  final AIModuleService _ai = AIModuleService();
  final ShipmentRepository _shipments = ShipmentRepository();
  final TextEditingController _inputA = TextEditingController();
  final TextEditingController _inputB = TextEditingController();
  bool _isRunning = false;
  String? _result;

  @override
  void dispose() {
    _inputA.dispose();
    _inputB.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.module.title)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(widget.module.subtitle, style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          ..._buildInputs(),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isRunning ? null : _runModule,
              icon: _isRunning
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.play_arrow_rounded),
              label: Text(_isRunning ? 'Running...' : 'Run Module'),
            ),
          ),
          if (_result != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(_result!, style: const TextStyle(color: AppColors.textPrimary)),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildInputs() {
    switch (widget.module.type) {
      case AIModuleType.ocr:
        _inputA.text = _inputA.text.isEmpty ? 'Waybill image sample' : _inputA.text;
        return [
          TextField(
            controller: _inputA,
            decoration: const InputDecoration(labelText: 'Document Source'),
          ),
        ];
      case AIModuleType.consistency:
        _inputA.text = _inputA.text.isEmpty ? '{"shipment":"KZ-001","fee":15000}' : _inputA.text;
        _inputB.text = _inputB.text.isEmpty ? '{"shipment":"KZ-001","fee":14000}' : _inputB.text;
        return [
          TextField(controller: _inputA, maxLines: 3, decoration: const InputDecoration(labelText: 'Paper JSON')),
          const SizedBox(height: 10),
          TextField(controller: _inputB, maxLines: 3, decoration: const InputDecoration(labelText: 'Digital JSON')),
        ];
      case AIModuleType.translation:
        _inputA.text = _inputA.text.isEmpty ? 'Border clearance pending' : _inputA.text;
        return [
          TextField(controller: _inputA, decoration: const InputDecoration(labelText: 'Text to translate')),
        ];
      case AIModuleType.borderDelay:
        return const [];
      case AIModuleType.behavior:
        return const [];
      case AIModuleType.offline:
        return const [];
      case AIModuleType.unification:
        _inputA.text = _inputA.text.isEmpty ? '{"exporter":"A Co","route":"Almaty"}' : _inputA.text;
        _inputB.text = _inputB.text.isEmpty ? '{"customs":"KZ Border","status":"Cleared"}' : _inputB.text;
        return [
          TextField(controller: _inputA, maxLines: 3, decoration: const InputDecoration(labelText: 'Source A JSON')),
          const SizedBox(height: 10),
          TextField(controller: _inputB, maxLines: 3, decoration: const InputDecoration(labelText: 'Source B JSON')),
        ];
      case AIModuleType.chatbot:
        _inputA.text = _inputA.text.isEmpty ? 'How to use electronics in customs declaration?' : _inputA.text;
        return [
          TextField(controller: _inputA, maxLines: 3, decoration: const InputDecoration(labelText: 'Ask the chat bot')),
        ];
    }
  }

  Future<void> _runModule() async {
    setState(() => _isRunning = true);
    try {
      String output;
      switch (widget.module.type) {
        case AIModuleType.ocr:
          output = await _ai.ocrAndDigitizeDocument(_inputA.text.trim());
          break;
        case AIModuleType.consistency:
          final paper = Map<String, dynamic>.from(jsonDecode(_inputA.text.trim()) as Map);
          final digital = Map<String, dynamic>.from(jsonDecode(_inputB.text.trim()) as Map);
          final mismatches = await _ai.matchDataConsistency(paper, digital);
          output = mismatches.isEmpty ? 'No mismatches found.' : mismatches.join('\n');
          break;
        case AIModuleType.translation:
          final translated = await _ai.translateLogisticsTerms({'text': _inputA.text.trim()}, toLanguage: 'kz + en');
          output = translated['text'] ?? '';
          break;
        case AIModuleType.borderDelay:
          final shipments = await _shipments.fetchShipments();
          final forecast = await _ai.forecastBorderDelay(shipments);
          output = 'Risk score: ${(forecast.riskScore * 100).toStringAsFixed(1)}%\n${forecast.summary}';
          break;
        case AIModuleType.behavior:
          output = await _ai.analyzeUserBehavior({
            'timestamp': DateTime.now().toIso8601String(),
            'session': 'mobile-user',
          });
          break;
        case AIModuleType.offline:
          output =
              'Offline-first is active conceptually.\nWhen network is unavailable, create/update actions stay in local cache and sync after reconnect.';
          break;
        case AIModuleType.unification:
          final a = Map<String, dynamic>.from(jsonDecode(_inputA.text.trim()) as Map);
          final b = Map<String, dynamic>.from(jsonDecode(_inputB.text.trim()) as Map);
          final unified = await _ai.unifyDataSources([a, b]);
          output = '$unified\nGenerated at ${DateFormat('dd MMM yyyy, HH:mm').format(DateTime.now())}';
          break;
        case AIModuleType.chatbot:
          output = _chatAnswer(_inputA.text.trim());
          break;
      }
      if (!mounted) return;
      setState(() => _result = output);
    } catch (_) {
      if (!mounted) return;
      setState(() => _result = 'Could not run module. Please check your input format and try again.');
    } finally {
      if (mounted) {
        setState(() => _isRunning = false);
      }
    }
  }

  String _chatAnswer(String q) {
    final query = q.toLowerCase();
    if (query.contains('electronics')) {
      return 'For electronics: include HS code, serial number, quantity, value in KZT, and safety certificate if required by customs.';
    }
    if (query.contains('offline')) {
      return 'Offline mode keeps your actions locally and syncs when internet returns. Continue working without data loss.';
    }
    if (query.contains('customs')) {
      return 'For customs authorities: attach invoice, waybill, exporter/importer IDs, and declaration references.';
    }
    return 'Assistant response: I can help with exporters/importers, logistics, customs process, translation, and shipment risk checks.';
  }
}

class _ModuleMeta {
  final AIModuleType type;
  final String title;
  final String subtitle;
  final IconData icon;

  const _ModuleMeta(this.type, this.title, this.subtitle, this.icon);
}

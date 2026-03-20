import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/waybill_models.dart';
import '../bloc/waybill_bloc.dart';
import 'edit_cargo_page.dart';

class ComparisonPage extends StatelessWidget {
  final WaybillModel waybill;
  final List<MismatchItem> mismatches;

  const ComparisonPage({super.key, required this.waybill, required this.mismatches});

  @override
  Widget build(BuildContext context) {
    final isReady = mismatches.isEmpty;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Comparison Result', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
      ),
      body: BlocListener<WaybillBloc, WaybillState>(
        listener: (context, state) {
          if (state is WaybillOperationSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Row(children: [
                const Icon(Icons.check_circle, color: AppColors.success, size: 18),
                const SizedBox(width: 8),
                Text(state.message),
              ])),
            );
            Navigator.pop(context);
          }
        },
        child: Column(
          children: [
            // Summary banner
            Container(
              margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: isReady
                    ? const LinearGradient(colors: [Color(0xFF00D8A4), Color(0xFF00A87F)], begin: Alignment.topLeft, end: Alignment.bottomRight)
                    : AppColors.errorGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(children: [
                Icon(
                  isReady ? Icons.verified_outlined : Icons.warning_amber_outlined,
                  color: Colors.white, size: 28,
                ),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(
                    isReady ? 'All Documents Match!' : '${mismatches.length} Mismatch${mismatches.length != 1 ? "es" : ""} Found',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                  ),
                  Text(
                    isReady
                        ? 'Your cargo documents are consistent and ready for border crossing.'
                        : 'Fix these issues before arriving at the border to avoid delays.',
                    style: const TextStyle(fontSize: 12, color: Colors.white70),
                  ),
                ])),
              ]),
            ),

            // Mismatches or all-clear
            Expanded(
              child: isReady
                  ? _AllClearView()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                      children: [
                        // Critical issues first
                        ..._buildSection(context, 'Critical Issues', mismatches.where((m) => m.severity == MismatchSeverity.critical).toList(), AppColors.error),
                        ..._buildSection(context, 'Warnings', mismatches.where((m) => m.severity == MismatchSeverity.warning).toList(), AppColors.warning),
                        ..._buildSection(context, 'Info', mismatches.where((m) => m.severity == MismatchSeverity.info).toList(), AppColors.info),

                        // Matched fields
                        if (waybill.paperData != null && waybill.electronicData != null) ...[
                          const SizedBox(height: 8),
                          _MatchedFieldsCard(paper: waybill.paperData!, electronic: waybill.electronicData!),
                        ],
                      ],
                    ),
            ),

            // Bottom actions
            if (!isReady)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.push(context, MaterialPageRoute(
                        builder: (_) => EditCargoPage(
                          waybillId: waybill.id,
                          initial: waybill.paperData,
                          label: 'Fix Paper Document',
                          mismatches: mismatches,
                        ),
                      )),
                      child: Container(
                        height: 48,
                        decoration: BoxDecoration(
                          gradient: AppColors.primaryGradient,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(child: Text('Fix Issues', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black))),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => context.read<WaybillBloc>().add(WaybillMarkReady(waybill.id)),
                    child: Container(
                      height: 48,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: const Center(child: Text('Mark Ready', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textSecondary))),
                    ),
                  ),
                ]),
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: GestureDetector(
                    onTap: () => context.read<WaybillBloc>().add(WaybillMarkReady(waybill.id)),
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: AppColors.primaryGradient,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Center(child: Text('Mark as Ready for Border ✓',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black))),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSection(BuildContext context, String title, List<MismatchItem> items, Color color) {
    if (items.isEmpty) return [];
    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Container(width: 3, height: 14, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 8),
          Text(title, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color, letterSpacing: 0.5)),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
            child: Text('${items.length}', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: color)),
          ),
        ]),
      ),
      ...items.map((m) => _MismatchCard(item: m, color: color)),
      const SizedBox(height: 12),
    ];
  }
}

class _MismatchCard extends StatelessWidget {
  final MismatchItem item;
  final Color color;
  const _MismatchCard({required this.item, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.compare_arrows, size: 15, color: color),
            const SizedBox(width: 6),
            Text(item.field, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: color)),
          ]),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _valueBox('Paper', item.paperValue, AppColors.warning)),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.arrow_forward, size: 14, color: AppColors.textMuted),
            ),
            Expanded(child: _valueBox('e-TTN', item.electronicValue, AppColors.info)),
          ]),
          if (item.suggestion.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(children: [
                const Icon(Icons.lightbulb_outline, size: 13, color: AppColors.accent),
                const SizedBox(width: 6),
                Expanded(child: Text(item.suggestion, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary))),
              ]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _valueBox(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: accent.withValues(alpha: 0.2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: accent, letterSpacing: 0.5)),
        const SizedBox(height: 3),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary), maxLines: 2),
      ]),
    );
  }
}

class _MatchedFieldsCard extends StatelessWidget {
  final CargoData paper, electronic;
  const _MatchedFieldsCard({required this.paper, required this.electronic});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [
          Icon(Icons.check_circle_outline, size: 15, color: AppColors.success),
          SizedBox(width: 6),
          Text('Matching Fields', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.success)),
        ]),
        const SizedBox(height: 10),
        _matchRow('Origin', paper.origin ?? '—', electronic.origin ?? '—'),
        _matchRow('Destination', paper.destination ?? '—', electronic.destination ?? '—'),
        _matchRow('Vehicle', paper.vehicleNumber ?? '—', electronic.vehicleNumber ?? '—'),
      ]),
    );
  }

  Widget _matchRow(String field, String a, String b) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        Text('$field: ', style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        Expanded(child: Text(a, style: const TextStyle(fontSize: 12, color: AppColors.textPrimary), maxLines: 1)),
      ]),
    );
  }
}

class _AllClearView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 90, height: 90,
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.verified, size: 44, color: AppColors.success),
          ),
          const SizedBox(height: 20),
          const Text('All Clear!', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'Paper document and e-TTN data match perfectly. Safe to proceed to border.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

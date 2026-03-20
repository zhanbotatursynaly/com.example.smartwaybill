import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';
import '../../../../data/models/models.dart';

class WaybillDetailScreen extends ConsumerStatefulWidget {
  final String waybillId;
  const WaybillDetailScreen({super.key, required this.waybillId});

  @override
  ConsumerState<WaybillDetailScreen> createState() => _WaybillDetailScreenState();
}

class _WaybillDetailScreenState extends ConsumerState<WaybillDetailScreen> {
  WaybillModel? _waybill;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _isLoading = true; _error = null; });
    try {
      final repo = ref.read(waybillRepositoryProvider);
      final w = await repo.getWaybill(widget.waybillId);
      setState(() { _waybill = w; _isLoading = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _isLoading = false; });
    }
  }

  Future<void> _fixMismatch(MismatchItem mismatch) async {
    final ctrl = TextEditingController(text: mismatch.electronicValue);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => _FixDialog(mismatch: mismatch, controller: ctrl),
    );

    if (result != null && _waybill != null) {
      try {
        final repo = ref.read(waybillRepositoryProvider);
        final updated = await repo.fixMismatch(_waybill!, mismatch, result);
        setState(() => _waybill = updated);
        ref.read(waybillListProvider.notifier).updateWaybill(updated);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
          );
        }
      }
    }
  }

  Future<void> _markReady() async {
    if (_waybill == null) return;
    try {
      final repo = ref.read(waybillRepositoryProvider);
      await repo.markAsReady(_waybill!.id);
      final updated = _waybill!.copyWith(status: WaybillStatus.ready);
      setState(() => _waybill = updated);
      ref.read(waybillListProvider.notifier).updateWaybill(updated);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('✅ Document marked as ready!'), backgroundColor: AppColors.success),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
        );
      }
    }
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete document?', style: TextStyle(color: AppColors.textPrimary)),
        content: const Text('This action cannot be undone.', style: TextStyle(color: AppColors.textSecondary)),
        actions: [
          TextButton(onPressed: () => ctx.pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => ctx.pop(true),
            child: const Text('Delete', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );

    if (confirm == true && _waybill != null) {
      try {
        final repo = ref.read(waybillRepositoryProvider);
        await repo.deleteWaybill(_waybill!.id);
        ref.read(waybillListProvider.notifier).removeWaybill(_waybill!.id);
        if (mounted) context.go('/waybills');
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.toString()), backgroundColor: AppColors.error),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Detail'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () => context.go('/waybills'),
        ),
        actions: [
          if (_waybill != null)
            PopupMenuButton<String>(
              color: AppColors.surface,
              icon: const Icon(Icons.more_vert_rounded),
              onSelected: (v) {
                if (v == 'delete') _delete();
              },
              itemBuilder: (_) => [
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(children: [
                    Icon(Icons.delete_outline, color: AppColors.error, size: 18),
                    SizedBox(width: 8),
                    Text('Delete', style: TextStyle(color: AppColors.error)),
                  ]),
                ),
              ],
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2))
          : _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : _buildDetail(),
    );
  }

  Widget _buildDetail() {
    final w = _waybill!;
    final data = w.extractedData;
    final eData = w.electronicData;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status banner
          if (w.status == WaybillStatus.ready)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_rounded, color: AppColors.success, size: 20),
                  SizedBox(width: 10),
                  Text('Document is ready for border crossing', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600, fontSize: 13)),
                ],
              ),
            ).animate().fadeIn(),

          // Header card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: AppColors.cardGradient,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Text('Status', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    const Spacer(),
                    StatusBadge(status: w.status),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  data?.cargoName ?? 'Unknown cargo',
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDate(w.createdAt),
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ).animate().fadeIn(),

          const SizedBox(height: 16),

          // Extracted data section
          _sectionTitle('Paper Document (Extracted)'),
          const SizedBox(height: 10),
          _dataCard(data),

          if (eData != null) ...[
            const SizedBox(height: 16),
            _sectionTitle('Electronic Document (e-TTN)'),
            const SizedBox(height: 10),
            _dataCard(eData),
          ],

          // Mismatches
          if (w.mismatches.isNotEmpty) ...[
            const SizedBox(height: 24),
            Row(
              children: [
                _sectionTitle('Mismatches'),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: w.openMismatchCount > 0
                        ? AppColors.error.withValues(alpha: 0.15)
                        : AppColors.success.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${w.openMismatchCount} open',
                    style: TextStyle(
                      color: w.openMismatchCount > 0 ? AppColors.error : AppColors.success,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...w.mismatches.map((m) => MismatchCard(
              mismatch: m,
              onFix: () => _fixMismatch(m),
            )),
          ] else ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.success.withValues(alpha: 0.2)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle_outline, color: AppColors.success, size: 20),
                  SizedBox(width: 10),
                  Text('No mismatches found', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
          ],

          // Action buttons
          if (w.status != WaybillStatus.ready) ...[
            const SizedBox(height: 28),
            GradientButton(
              label: 'Mark as Ready for Border',
              onPressed: w.openMismatchCount == 0 ? _markReady : null,
              icon: Icons.flag_rounded,
            ),
            if (w.openMismatchCount > 0)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  'Fix all critical mismatches before marking as ready',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(title, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600, letterSpacing: 0.3));
  }

  Widget _dataCard(CargoData? data) {
    if (data == null) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.cardGradient,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          _dataRow('Cargo Name', data.cargoName),
          _dataRow('Weight', '${data.weight.toStringAsFixed(2)} ${data.weightUnit}'),
          _dataRow('Quantity', data.quantity.toString()),
          _dataRow('HS Code', data.hsCode ?? '-'),
          _dataRow('Sender', data.senderName ?? '-'),
          _dataRow('Receiver', data.receiverName ?? '-'),
          _dataRow('Vehicle Plate', data.vehicleNumber ?? '-'),
          _dataRow('Driver', data.driverName ?? '-'),
        ],
      ),
    );
  }

  Widget _dataRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ),
          Expanded(
            child: Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}

// ─────────────────────────────────────────────
// FIX DIALOG
// ─────────────────────────────────────────────

class _FixDialog extends StatelessWidget {
  final MismatchItem mismatch;
  final TextEditingController controller;

  const _FixDialog({required this.mismatch, required this.controller});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Fix: ${mismatch.field}',
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w600),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row('Paper', mismatch.paperValue),
          const SizedBox(height: 8),
          _row('Electronic', mismatch.electronicValue),
          const SizedBox(height: 20),
          const Text('Corrected value:', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            style: const TextStyle(color: AppColors.textPrimary),
            decoration: const InputDecoration(
              filled: true,
              fillColor: AppColors.surfaceLight,
              border: OutlineInputBorder(borderSide: BorderSide(color: AppColors.border)),
              focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.accent)),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => context.pop(), child: const Text('Cancel', style: TextStyle(color: AppColors.textMuted))),
        ElevatedButton(
          onPressed: () => context.pop(controller.text),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: AppColors.primary,
            minimumSize: const Size(80, 36),
          ),
          child: const Text('Apply Fix'),
        ),
      ],
    );
  }

  Widget _row(String label, String value) {
    return Row(
      children: [
        Text('$label: ', style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        Expanded(
          child: Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 12, fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }
}

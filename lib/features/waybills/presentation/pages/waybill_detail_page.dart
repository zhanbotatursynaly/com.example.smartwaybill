
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/constants/app_constants.dart';
import '../../domain/waybill_models.dart';
import '../bloc/waybill_bloc.dart';

class WaybillDetailPage extends StatefulWidget {
  final WaybillModel waybill;
  const WaybillDetailPage({super.key, required this.waybill});
  @override State<WaybillDetailPage> createState() => _WaybillDetailPageState();
}

class _WaybillDetailPageState extends State<WaybillDetailPage> {
  late WaybillModel _waybill;
  bool _isEditing = false;

  // Edit controllers
  late TextEditingController _cargoCtrl;
  late TextEditingController _weightCtrl;
  late TextEditingController _qtyCtrl;
  late TextEditingController _hsCtrl;

  @override
  void initState() {
    super.initState();
    _waybill = widget.waybill;
    _initControllers();
  }

  void _initControllers() {
    final d = _waybill.paperData;
    _cargoCtrl = TextEditingController(text: d?.cargoName ?? '');
    _weightCtrl = TextEditingController(text: d?.weight.toString() ?? '');
    _qtyCtrl = TextEditingController(text: d?.quantity.toString() ?? '');
    _hsCtrl = TextEditingController(text: d?.hsCode ?? '');
  }

  @override
  void dispose() {
    _cargoCtrl.dispose(); _weightCtrl.dispose(); _qtyCtrl.dispose(); _hsCtrl.dispose();
    super.dispose();
  }

  void _saveFixed() {
    final fixed = (_waybill.paperData ?? const CargoData(cargoName: '', weight: 0, quantity: 0)).copyWith(
      cargoName: _cargoCtrl.text.trim(),
      weight: double.tryParse(_weightCtrl.text.trim()) ?? _waybill.paperData?.weight,
      quantity: int.tryParse(_qtyCtrl.text.trim()) ?? _waybill.paperData?.quantity,
      hsCode: _hsCtrl.text.trim().isEmpty ? null : _hsCtrl.text.trim(),
    );
    context.read<WaybillBloc>().add(WaybillFixed(_waybill.id, fixed));
    setState(() {
      _isEditing = false;
      _waybill = _waybill.copyWith(
        fixedData: fixed, status: WaybillStatus.ready, mismatches: [],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_waybill.title),
        actions: [
          if (_waybill.status == WaybillStatus.mismatch)
            TextButton.icon(
              onPressed: () => setState(() => _isEditing = !_isEditing),
              icon: Icon(_isEditing ? Icons.close : Icons.edit_outlined, size: 18, color: AppColors.primary),
              label: Text(_isEditing ? 'Cancel' : 'Fix Errors', style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700)),
            ),
        ],
      ),
      body: BlocListener<WaybillBloc, WaybillState>(
        listener: (context, state) {
          if (state is WaybillActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
            if (state.message.contains('Ready') || state.message.contains('border')) {
              Navigator.pop(context);
            }
          }
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StatusBanner(waybill: _waybill),
              const SizedBox(height: 20),
              if (_waybill.mismatches.isNotEmpty) ...[
                _MismatchesSection(mismatches: _waybill.mismatches),
                const SizedBox(height: 20),
              ],
              if (_isEditing)
                _EditForm(
                  cargoCtrl: _cargoCtrl,
                  weightCtrl: _weightCtrl,
                  qtyCtrl: _qtyCtrl,
                  hsCtrl: _hsCtrl,
                  onSave: _saveFixed,
                )
              else ...[
                if (_waybill.paperData != null) ...[
                  const _SectionTitle('Paper Document (CMR/TTN)'),
                  const SizedBox(height: 10),
                  _DataTable(data: _waybill.paperData!, highlight: _waybill.mismatches.map((m) => m.field).toSet()),
                  const SizedBox(height: 20),
                ],
                if (_waybill.electronicData != null) ...[
                  const _SectionTitle('Electronic Document (e-TTN)'),
                  const SizedBox(height: 10),
                  _DataTable(data: _waybill.electronicData!, highlight: const {}),
                  const SizedBox(height: 20),
                ],
                if (_waybill.fixedData != null) ...[
                  const _SectionTitle('Fixed / Corrected Version'),
                  const SizedBox(height: 10),
                  _DataTable(data: _waybill.fixedData!, highlight: const {}, isFixed: true),
                  const SizedBox(height: 20),
                ],
              ],
              if (_waybill.status == WaybillStatus.ready)
                _ReadyBanner(),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  final WaybillModel waybill;
  const _StatusBanner({required this.waybill});

  @override
  Widget build(BuildContext context) {
    final isReady = waybill.status == WaybillStatus.ready;
    final isError = waybill.status == WaybillStatus.mismatch;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isReady ? AppColors.success.withValues(alpha: 0.1) : isError ? AppColors.error.withValues(alpha: 0.1) : AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isReady ? AppColors.success.withValues(alpha: 0.3) : isError ? AppColors.error.withValues(alpha: 0.3) : AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: isReady ? AppColors.success.withValues(alpha: 0.2) : isError ? AppColors.error.withValues(alpha: 0.2) : AppColors.surfaceElevated,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isReady ? Icons.check_circle : isError ? Icons.warning_rounded : Icons.hourglass_empty,
              color: isReady ? AppColors.success : isError ? AppColors.error : AppColors.textSecondary,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isReady ? 'Ready for Border Crossing' : isError ? 'Mismatches Detected' : 'Draft',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700,
                    color: isReady ? AppColors.success : isError ? AppColors.error : AppColors.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  isReady ? 'All documents match — safe to proceed' :
                  isError ? '${waybill.mismatchCount} issue(s) found — fix before crossing' : 'Upload complete',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MismatchesSection extends StatelessWidget {
  final List<MismatchItem> mismatches;
  const _MismatchesSection({required this.mismatches});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          const Icon(Icons.warning_rounded, color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Text('${mismatches.length} Mismatch${mismatches.length > 1 ? "es" : ""} Found',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.error)),
        ]),
        const SizedBox(height: 10),
        ...mismatches.map((m) => _MismatchCard(mismatch: m)),
      ],
    );
  }
}

class _MismatchCard extends StatelessWidget {
  final MismatchItem mismatch;
  const _MismatchCard({required this.mismatch});

  Color get _severityColor {
    switch (mismatch.severity) {
      case MismatchSeverity.critical: return AppColors.error;
      case MismatchSeverity.high: return const Color(0xFFFF7043);
      case MismatchSeverity.medium: return AppColors.warning;
      case MismatchSeverity.low: return AppColors.info;
      case MismatchSeverity.warning: return AppColors.warning;
      case MismatchSeverity.info: return AppColors.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border(left: BorderSide(color: _severityColor, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: _severityColor.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(4)),
                child: Text(mismatch.severity.name.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _severityColor, letterSpacing: 0.5)),
              ),
              const SizedBox(width: 8),
              Text(mismatch.field, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            ],
          ),
          const SizedBox(height: 8),
          _valueRow('Paper:', mismatch.paperValue, AppColors.warning),
          const SizedBox(height: 4),
          _valueRow('e-TTN:', mismatch.electronicValue, AppColors.info),
          const SizedBox(height: 6),
          Text(mismatch.description, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _valueRow(String label, String value, Color color) {
    return Row(
      children: [
        SizedBox(width: 50, child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted))),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
          child: Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ),
      ],
    );
  }
}

class _DataTable extends StatelessWidget {
  final CargoData data;
  final Set<String> highlight;
  final bool isFixed;
  const _DataTable({required this.data, required this.highlight, this.isFixed = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isFixed ? AppColors.success.withValues(alpha: 0.05) : AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isFixed ? AppColors.success.withValues(alpha: 0.3) : AppColors.border),
      ),
      child: Column(
        children: [
          _dataRow('Cargo Name', data.cargoName, highlight.contains('Cargo Name')),
          _dataRow('Weight', '${data.weight} ${data.weightUnit}', highlight.contains('Weight')),
          _dataRow('Quantity', '${data.quantity} ${data.quantityUnit}', highlight.contains('Quantity')),
          if (data.hsCode != null) _dataRow('HS Code', data.hsCode!, highlight.contains('HS Code')),
          if (data.origin != null) _dataRow('Origin', data.origin!, false),
          if (data.destination != null) _dataRow('Destination', data.destination!, false),
          if (data.vehicleNumber != null) _dataRow('Vehicle', data.vehicleNumber!, false),
          if (data.driverName != null) _dataRow('Driver', data.driverName!, false),
        ],
      ),
    );
  }

  Widget _dataRow(String label, String value, bool isHighlighted) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(width: 100, child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
          Expanded(
            child: Container(
              padding: isHighlighted ? const EdgeInsets.symmetric(horizontal: 8, vertical: 2) : EdgeInsets.zero,
              decoration: isHighlighted
                  ? BoxDecoration(color: AppColors.error.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4))
                  : null,
              child: Text(value, style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600,
                color: isHighlighted ? AppColors.error : AppColors.textPrimary,
              )),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditForm extends StatelessWidget {
  final TextEditingController cargoCtrl, weightCtrl, qtyCtrl, hsCtrl;
  final VoidCallback onSave;
  const _EditForm({required this.cargoCtrl, required this.weightCtrl, required this.qtyCtrl, required this.hsCtrl, required this.onSave});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Fix Document Data', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text('Update values to match electronic document', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          _field('Cargo Name', cargoCtrl, context),
          const SizedBox(height: 12),
          _field('Weight (kg)', weightCtrl, context, isNumber: true),
          const SizedBox(height: 12),
          _field('Quantity', qtyCtrl, context, isNumber: true),
          const SizedBox(height: 12),
          _field('HS Code', hsCtrl, context),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: onSave,
              child: Container(
                height: 48,
                decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(10)),
                child: const Center(child: Text('Mark as Fixed & Ready', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black))),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, BuildContext ctx, {bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
          decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);
  @override
  Widget build(BuildContext context) {
    return Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.5));
  }
}

class _ReadyBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.success.withValues(alpha: 0.2), AppColors.success.withValues(alpha: 0.05)],
          begin: Alignment.topLeft, end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          Container(
            width: 48, height: 48,
            decoration: BoxDecoration(color: AppColors.success.withValues(alpha: 0.2), shape: BoxShape.circle),
            child: const Icon(Icons.verified, color: AppColors.success, size: 26),
          ),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ready for Border Crossing', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.success)),
                SizedBox(height: 4),
                Text('All fields verified. You are clear to proceed to the border checkpoint.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/waybill_models.dart';
import '../bloc/waybill_bloc.dart';

class EditCargoPage extends StatefulWidget {
  final String waybillId;
  final CargoData? initial;
  final String label;
  final List<MismatchItem>? mismatches;

  const EditCargoPage({
    super.key,
    required this.waybillId,
    this.initial,
    required this.label,
    this.mismatches,
  });

  @override State<EditCargoPage> createState() => _EditCargoPageState();
}

class _EditCargoPageState extends State<EditCargoPage> {
  final _cargoNameCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _quantityCtrl = TextEditingController();
  final _hsCodeCtrl = TextEditingController();
  final _senderCtrl = TextEditingController();
  final _receiverCtrl = TextEditingController();
  final _originCtrl = TextEditingController();
  final _destinationCtrl = TextEditingController();
  final _vehicleCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  String _weightUnit = 'kg';
  String _quantityUnit = 'pcs';

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      final d = widget.initial!;
      _cargoNameCtrl.text = d.cargoName;
      _weightCtrl.text = d.weight.toString();
      _quantityCtrl.text = d.quantity.toString();
      _hsCodeCtrl.text = d.hsCode ?? '';
      _senderCtrl.text = d.senderName ?? '';
      _receiverCtrl.text = d.receiverName ?? '';
      _originCtrl.text = d.origin ?? '';
      _destinationCtrl.text = d.destination ?? '';
      _vehicleCtrl.text = d.vehicleNumber ?? '';
      _weightUnit = d.weightUnit;
      _quantityUnit = d.quantityUnit;
    }
  }

  @override
  void dispose() {
    for (var c in [_cargoNameCtrl, _weightCtrl, _quantityCtrl, _hsCodeCtrl,
      _senderCtrl, _receiverCtrl, _originCtrl, _destinationCtrl, _vehicleCtrl]) {
      c.dispose();
    }
    super.dispose();
  }

  bool _isMismatchField(String fieldLabel) {
    if (widget.mismatches == null) return false;
    return widget.mismatches!.any((m) => m.field.toLowerCase().contains(fieldLabel.toLowerCase()));
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final data = CargoData(
      cargoName: _cargoNameCtrl.text.trim(),
      weight: double.tryParse(_weightCtrl.text) ?? 0,
      weightUnit: _weightUnit,
      quantity: int.tryParse(_quantityCtrl.text) ?? 0,
      quantityUnit: _quantityUnit,
      hsCode: _hsCodeCtrl.text.trim().isEmpty ? null : _hsCodeCtrl.text.trim(),
      senderName: _senderCtrl.text.trim().isEmpty ? null : _senderCtrl.text.trim(),
      receiverName: _receiverCtrl.text.trim().isEmpty ? null : _receiverCtrl.text.trim(),
      origin: _originCtrl.text.trim().isEmpty ? null : _originCtrl.text.trim(),
      destination: _destinationCtrl.text.trim().isEmpty ? null : _destinationCtrl.text.trim(),
      vehicleNumber: _vehicleCtrl.text.trim().isEmpty ? null : _vehicleCtrl.text.trim(),
    );
    context.read<WaybillBloc>().add(WaybillFixed(widget.waybillId, data));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary))),
      body: BlocConsumer<WaybillBloc, WaybillState>(
        listener: (context, state) {
          if (state is WaybillActionSuccess) {
            Navigator.pop(context);
          }
          if (state is WaybillError) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
          }
        },
        builder: (context, state) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Mismatch hints
                  if (widget.mismatches != null && widget.mismatches!.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(children: [
                            Icon(Icons.edit_note, color: AppColors.warning, size: 16),
                            SizedBox(width: 6),
                            Text('Fields to fix are highlighted', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.warning)),
                          ]),
                          const SizedBox(height: 8),
                          ...widget.mismatches!.map((m) => Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text('• ${m.field}: "${m.paperValue}" → "${m.electronicValue}"',
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                          )),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Fields
                  _buildField('Cargo Name', _cargoNameCtrl, hasMismatch: _isMismatchField('cargo'),
                    validator: (v) => v!.isEmpty ? 'Required' : null),
                  const SizedBox(height: 14),

                  Row(children: [
                    Expanded(child: _buildField('Weight', _weightCtrl, hasMismatch: _isMismatchField('weight'),
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      validator: (v) => v!.isEmpty ? 'Required' : null)),
                    const SizedBox(width: 10),
                    _unitDropdown(_weightUnit, ['kg', 'ton', 'g'], (v) => setState(() => _weightUnit = v!)),
                  ]),
                  const SizedBox(height: 14),

                  Row(children: [
                    Expanded(child: _buildField('Quantity', _quantityCtrl, hasMismatch: _isMismatchField('quantity'),
                      keyboardType: TextInputType.number,
                      validator: (v) => v!.isEmpty ? 'Required' : null)),
                    const SizedBox(width: 10),
                    _unitDropdown(_quantityUnit, ['pcs', 'boxes', 'pallets', 'bags', 'tons'], (v) => setState(() => _quantityUnit = v!)),
                  ]),
                  const SizedBox(height: 14),

                  _buildField('HS Code', _hsCodeCtrl, hasMismatch: _isMismatchField('hs'),
                    hint: 'e.g. 1001.99.00'),
                  const SizedBox(height: 14),
                  _buildField('Sender Name', _senderCtrl, hasMismatch: _isMismatchField('sender')),
                  const SizedBox(height: 14),
                  _buildField('Receiver Name', _receiverCtrl, hasMismatch: _isMismatchField('receiver')),
                  const SizedBox(height: 14),
                  _buildField('Origin', _originCtrl),
                  const SizedBox(height: 14),
                  _buildField('Destination', _destinationCtrl),
                  const SizedBox(height: 14),
                  _buildField('Vehicle Number', _vehicleCtrl, hint: 'e.g. KZ 1234 AB'),
                  const SizedBox(height: 32),

                  SizedBox(
                    width: double.infinity,
                    child: state is WaybillLoading
                        ? Container(
                            height: 52,
                            decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)),
                            child: const Center(child: SizedBox(width: 22, height: 22,
                              child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.5))),
                          )
                        : GestureDetector(
                            onTap: _save,
                            child: Container(
                              height: 52,
                              decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)),
                              child: const Center(child: Text('Save & Re-Compare',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black))),
                            ),
                          ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildField(String label, TextEditingController ctrl, {
    bool hasMismatch = false, String? hint, TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary, letterSpacing: 0.5)),
          if (hasMismatch) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(color: AppColors.error.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(4)),
              child: const Text('MISMATCH', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.error, letterSpacing: 0.5)),
            ),
          ],
        ]),
        const SizedBox(height: 6),
        TextFormField(
          controller: ctrl,
          keyboardType: keyboardType,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: hasMismatch ? AppColors.error.withValues(alpha: 0.5) : AppColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: hasMismatch ? AppColors.error : AppColors.primary, width: 1.5),
            ),
          ),
          validator: validator,
        ),
      ],
    );
  }

  Widget _unitDropdown(String value, List<String> options, ValueChanged<String?> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          dropdownColor: AppColors.surfaceElevated,
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
          items: options.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }
}

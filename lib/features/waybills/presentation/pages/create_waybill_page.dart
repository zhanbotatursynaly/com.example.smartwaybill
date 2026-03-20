import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_theme.dart';
import '../bloc/waybill_bloc.dart';
import 'waybill_detail_page.dart';

class CreateWaybillPage extends StatefulWidget {
  const CreateWaybillPage({super.key});
  @override State<CreateWaybillPage> createState() => _CreateWaybillPageState();
}

class _CreateWaybillPageState extends State<CreateWaybillPage> {
  final _titleCtrl = TextEditingController();
  final _docNumCtrl = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _titleCtrl.dispose(); _docNumCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Waybill')),
      body: BlocConsumer<WaybillBloc, WaybillState>(
        listener: (context, state) {
          if (state is WaybillOperationSuccess) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => WaybillDetailPage(waybill: state.waybill)),
            );
          }
          if (state is WaybillError) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message)));
          }
        },
        builder: (context, state) {
          return SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Info card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.secondary.withValues(alpha: 0.2)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.info_outline, color: AppColors.secondary, size: 18),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Create a waybill to scan your CMR/TTN and detect mismatches before the border.',
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  _label('Waybill Title'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _titleCtrl,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      hintText: 'e.g. CMR-2024-001 / Wheat Shipment',
                      prefixIcon: Icon(Icons.description_outlined, color: AppColors.textMuted, size: 20),
                    ),
                    validator: (v) => v == null || v.isEmpty ? 'Title is required' : null,
                  ),
                  const SizedBox(height: 20),

                  _label('Document Number (optional)'),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _docNumCtrl,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      hintText: 'e.g. TTN-2024-00123',
                      prefixIcon: Icon(Icons.tag, color: AppColors.textMuted, size: 20),
                    ),
                  ),
                  const SizedBox(height: 40),

                  SizedBox(
                    width: double.infinity,
                    child: state is WaybillLoading
                        ? Container(
                            height: 52,
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Center(child: SizedBox(
                              width: 22, height: 22,
                              child: CircularProgressIndicator(color: Colors.black, strokeWidth: 2.5),
                            )),
                          )
                        : GestureDetector(
                            onTap: () {
                              if (_formKey.currentState!.validate()) {
                                context.read<WaybillBloc>().add(WaybillCreateRequested(
                                  title: _titleCtrl.text.trim(),
                                  documentNumber: _docNumCtrl.text.trim().isEmpty ? null : _docNumCtrl.text.trim(),
                                ));
                              }
                            },
                            child: Container(
                              height: 52,
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Center(child: Text(
                                'Create & Continue',
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black),
                              )),
                            ),
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _label(String text) => Text(text,
    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary, letterSpacing: 0.5));
}


import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../waybills/domain/waybill_models.dart';
import '../../waybills/presentation/bloc/waybill_bloc.dart';
import '../../waybills/presentation/pages/waybill_detail_page.dart';

class ScanPage extends StatefulWidget {
  const ScanPage({super.key});
  @override State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> {
  File? _selectedImage;
  CargoData? _extracted;
  final _picker = ImagePicker();
  int _step = 0; // 0=pick, 1=extracting, 2=review, 3=compare

  // Electronic data controllers
  final _eCargoCtrl = TextEditingController();
  final _eWeightCtrl = TextEditingController();
  final _eQtyCtrl = TextEditingController();
  final _eHsCtrl = TextEditingController();

  @override
  void dispose() {
    _eCargoCtrl.dispose(); _eWeightCtrl.dispose();
    _eQtyCtrl.dispose(); _eHsCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked == null) return;
    setState(() { _selectedImage = File(picked.path); _step = 1; });
    _simulateExtract();
  }

  /// Simulates OCR extraction (replace with real API call via WaybillBloc)
  Future<void> _simulateExtract() async {
    setState(() => _step = 1);
    await Future.delayed(const Duration(seconds: 2));
    setState(() {
      _extracted = const CargoData(
        cargoName: 'Wheat Flour',
        weight: 20000,
        weightUnit: 'kg',
        quantity: 400,
        quantityUnit: 'bags',
        hsCode: '1101.00',
        origin: 'Almaty, KZ',
        destination: 'Tashkent, UZ',
        vehicleNumber: 'A 123 BC',
        driverName: 'Ivan Petrov',
      );
      _step = 2;
    });
  }

  void _proceedToCompare() {
    setState(() => _step = 3);
  }

  void _runComparison() {
    final eCargo = _eCargoCtrl.text.trim();
    final eWeight = double.tryParse(_eWeightCtrl.text.trim()) ?? 0;
    final eQty = int.tryParse(_eQtyCtrl.text.trim()) ?? 0;

    if (eCargo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter e-TTN cargo name')));
      return;
    }

    final eTtn = CargoData(
      cargoName: eCargo,
      weight: eWeight,
      weightUnit: 'kg',
      quantity: eQty,
      quantityUnit: 'bags',
      hsCode: _eHsCtrl.text.trim().isEmpty ? null : _eHsCtrl.text.trim(),
    );

    final mismatches = WaybillComparer.compare(_extracted!, eTtn);
    final status = WaybillComparer.suggestStatus(mismatches);

    final waybill = WaybillModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: '',
      title: 'Waybill ${DateTime.now().day}/${DateTime.now().month}',
      status: status,
      paperData: _extracted,
      electronicData: eTtn,
      mismatches: mismatches,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    context.read<WaybillBloc>().add(WaybillCreated(waybill));

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => WaybillDetailPage(waybill: waybill)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Document'),
        leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _StepIndicator(step: _step),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child: _buildStep(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0: return _PickStep(onCamera: () => _pickImage(ImageSource.camera), onGallery: () => _pickImage(ImageSource.gallery));
      case 1: return _ExtractingStep(image: _selectedImage!);
      case 2: return _ReviewStep(extracted: _extracted!, image: _selectedImage!, onContinue: _proceedToCompare);
      case 3: return _CompareStep(
        extracted: _extracted!,
        cargoCtrl: _eCargoCtrl, weightCtrl: _eWeightCtrl,
        qtyCtrl: _eQtyCtrl, hsCtrl: _eHsCtrl,
        onCompare: _runComparison,
      );
      default: return const SizedBox();
    }
  }
}

class _StepIndicator extends StatelessWidget {
  final int step;
  const _StepIndicator({required this.step});

  @override
  Widget build(BuildContext context) {
    final steps = ['Upload', 'Extract', 'Review', 'Compare'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        children: List.generate(steps.length, (i) {
          final isActive = i == step;
          final isDone = i < step;
          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        width: 28, height: 28,
                        decoration: BoxDecoration(
                          color: isDone ? AppColors.primary : isActive ? AppColors.primary.withValues(alpha: 0.2) : AppColors.surfaceElevated,
                          shape: BoxShape.circle,
                          border: Border.all(color: isActive || isDone ? AppColors.primary : AppColors.border, width: 1.5),
                        ),
                        child: Center(
                          child: isDone
                              ? const Icon(Icons.check, size: 14, color: Colors.black)
                              : Text('${i+1}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isActive ? AppColors.primary : AppColors.textMuted)),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(steps[i], style: TextStyle(fontSize: 10, color: isActive ? AppColors.primary : AppColors.textMuted)),
                    ],
                  ),
                ),
                if (i < steps.length - 1)
                  Container(height: 1.5, width: 20, color: i < step ? AppColors.primary : AppColors.border),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _PickStep extends StatelessWidget {
  final VoidCallback onCamera, onGallery;
  const _PickStep({required this.onCamera, required this.onGallery});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100, height: 100,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: const Icon(Icons.document_scanner, size: 48, color: Colors.black),
          ),
          const SizedBox(height: 24),
          const Text('Upload CMR / TTN', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          const SizedBox(height: 8),
          const Text('Take a photo or upload from gallery\nto extract cargo data automatically', textAlign: TextAlign.center, style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5)),
          const SizedBox(height: 40),
          _OptionCard(
            icon: Icons.camera_alt_outlined,
            title: 'Take Photo',
            subtitle: 'Use camera to scan document',
            onTap: onCamera,
          ),
          const SizedBox(height: 12),
          _OptionCard(
            icon: Icons.photo_library_outlined,
            title: 'Upload from Gallery',
            subtitle: 'Select existing image',
            onTap: onGallery,
          ),
          const SizedBox(height: 16),
          const Text('Supports: CMR, TTN, e-TTN, Invoice', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;
  const _OptionCard({required this.icon, required this.title, required this.subtitle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
        child: Row(
          children: [
            Container(
              width: 48, height: 48,
              decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                  Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 20),
          ],
        ),
      ),
    );
  }
}

class _ExtractingStep extends StatelessWidget {
  final File image;
  const _ExtractingStep({required this.image});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.file(image, height: 200, width: double.infinity, fit: BoxFit.cover),
          ),
          const SizedBox(height: 32),
          const CircularProgressIndicator(color: AppColors.primary, strokeWidth: 3),
          const SizedBox(height: 20),
          const Text('Extracting Data with AI...', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 6),
          const Text('Analyzing cargo name, weight, codes...', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _ReviewStep extends StatelessWidget {
  final CargoData extracted;
  final File image;
  final VoidCallback onContinue;
  const _ReviewStep({required this.extracted, required this.image, required this.onContinue});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(children: [
            Icon(Icons.check_circle, color: AppColors.success, size: 20),
            SizedBox(width: 8),
            Text('Extraction Complete', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.success)),
          ]),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(image, height: 140, width: double.infinity, fit: BoxFit.cover),
          ),
          const SizedBox(height: 16),
          const Text('Extracted from Paper Document', style: TextStyle(fontSize: 13, color: AppColors.textSecondary, fontWeight: FontWeight.w600, letterSpacing: 0.5)),
          const SizedBox(height: 10),
          _DataCard(data: extracted),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: onContinue,
              child: Container(
                height: 52,
                decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)),
                child: const Center(child: Text('Compare with e-TTN →', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black))),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DataCard extends StatelessWidget {
  final CargoData data;
  const _DataCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
      child: Column(
        children: [
          _dataRow('Cargo', data.cargoName),
          _dataRow('Weight', '${data.weight} ${data.weightUnit}'),
          _dataRow('Quantity', '${data.quantity} ${data.quantityUnit}'),
          if (data.hsCode != null) _dataRow('HS Code', data.hsCode!),
          if (data.origin != null) _dataRow('From', data.origin!),
          if (data.destination != null) _dataRow('To', data.destination!),
          if (data.vehicleNumber != null) _dataRow('Vehicle', data.vehicleNumber!),
          if (data.driverName != null) _dataRow('Driver', data.driverName!),
        ],
      ),
    );
  }

  Widget _dataRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(width: 90, child: Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary))),
        ],
      ),
    );
  }
}

class _CompareStep extends StatelessWidget {
  final CargoData extracted;
  final TextEditingController cargoCtrl, weightCtrl, qtyCtrl, hsCtrl;
  final VoidCallback onCompare;
  const _CompareStep({required this.extracted, required this.cargoCtrl, required this.weightCtrl, required this.qtyCtrl, required this.hsCtrl, required this.onCompare});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Enter e-TTN Data', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text('Input the electronic document values', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 20),
          _field('Cargo Name *', 'e.g. Wheat Flour', cargoCtrl, context),
          const SizedBox(height: 12),
          _field('Weight (kg) *', 'e.g. 20000', weightCtrl, context, isNumber: true),
          const SizedBox(height: 12),
          _field('Quantity (bags)', 'e.g. 400', qtyCtrl, context, isNumber: true),
          const SizedBox(height: 12),
          _field('HS Code', 'e.g. 1101.00', hsCtrl, context),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
            child: const Row(children: [
              Icon(Icons.info_outline, color: AppColors.info, size: 18),
              SizedBox(width: 10),
              Expanded(child: Text('SmartWaybill will detect any mismatches and calculate risk before border', style: TextStyle(fontSize: 12, color: AppColors.textSecondary))),
            ]),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: onCompare,
              child: Container(
                height: 52,
                decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(12)),
                child: const Center(child: Text('Run Comparison', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black))),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(String label, String hint, TextEditingController ctrl, BuildContext ctx, {bool isNumber = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: isNumber ? TextInputType.number : TextInputType.text,
          style: const TextStyle(color: AppColors.textPrimary),
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    );
  }
}

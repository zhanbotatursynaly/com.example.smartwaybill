import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';

class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key});

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  final _picker = ImagePicker();

  Future<void> _pickImage(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      imageQuality: 90,
      maxWidth: 2048,
    );
    if (file != null && mounted) {
      await ref.read(scanProvider.notifier).processImage(file.path);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scanState = ref.watch(scanProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Document'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_rounded),
          onPressed: () {
            ref.read(scanProvider.notifier).reset();
            context.go('/home');
          },
        ),
      ),
      body: SafeArea(
        child: _buildBody(context, scanState),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ScanState state) {
    switch (state.step) {
      case ScanStep.idle:
        return _IdleView(onCamera: () => _pickImage(ImageSource.camera), onGallery: () => _pickImage(ImageSource.gallery));
      case ScanStep.processing:
      case ScanStep.comparing:
        return _ProcessingView(state: state);
      case ScanStep.done:
        return _DoneView(
          state: state,
          onView: () {
            final waybillId = state.result?.id;
            if (waybillId != null) {
              ref.read(scanProvider.notifier).reset();
              context.go('/waybills/$waybillId');
            }
          },
          onScanAnother: () => ref.read(scanProvider.notifier).reset(),
        );
      case ScanStep.error:
        return _ErrorView(
          error: state.error ?? 'Unknown error',
          onRetry: () => ref.read(scanProvider.notifier).reset(),
        );
    }
  }
}

// ─────────────────────────────────────────────
// IDLE — choose source
// ─────────────────────────────────────────────

class _IdleView extends StatelessWidget {
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  const _IdleView({required this.onCamera, required this.onGallery});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Scanner frame illustration
                Container(
                  width: 240,
                  height: 300,
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.accent, width: 2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Stack(
                    children: [
                      _corner(top: 0, left: 0),
                      _corner(top: 0, right: 0, flipH: true),
                      _corner(bottom: 0, left: 0, flipV: true),
                      _corner(bottom: 0, right: 0, flipH: true, flipV: true),
                      const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.description_outlined, color: AppColors.textMuted, size: 52),
                            SizedBox(height: 12),
                            Text(
                              'CMR / TTN',
                              style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 2000.ms, color: AppColors.accent.withValues(alpha: 0.1)),

                const SizedBox(height: 32),

                const Text(
                  'Position document within frame',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
                ),
                const SizedBox(height: 8),
                const Text(
                  'AI will extract all data automatically',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
              ],
            ),
          ),

          // Action buttons
          GradientButton(
            label: 'Open Camera',
            onPressed: onCamera,
            icon: Icons.camera_alt_rounded,
          ),

          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: onGallery,
            icon: const Icon(Icons.photo_library_outlined, size: 18),
            label: const Text('Upload from Gallery'),
          ),

          const SizedBox(height: 12),

          const Text(
            'Supports CMR, TTN, e-TTN, invoice documents',
            style: TextStyle(color: AppColors.textMuted, fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _corner({double? top, double? bottom, double? left, double? right, bool flipH = false, bool flipV = false}) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: Transform(
        transform: Matrix4.diagonal3Values(
          flipH ? -1.0 : 1.0,
          flipV ? -1.0 : 1.0,
          1.0,
        ),
        alignment: Alignment.center,
        child: CustomPaint(
          size: const Size(24, 24),
          painter: _CornerPainter(),
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.accent
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(0, size.height * 0.5)
      ..lineTo(0, 0)
      ..lineTo(size.width * 0.5, 0);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ─────────────────────────────────────────────
// PROCESSING
// ─────────────────────────────────────────────

class _ProcessingView extends StatelessWidget {
  final ScanState state;
  const _ProcessingView({required this.state});

  @override
  Widget build(BuildContext context) {
    final steps = [
      (0.1, 'Uploading document...', Icons.cloud_upload_outlined),
      (0.3, 'AI extracting data...', Icons.psychology_outlined),
      (0.6, 'Comparing with e-TTN...', Icons.compare_arrows_rounded),
      (0.9, 'Detecting mismatches...', Icons.search_rounded),
    ];

    final currentStep = steps.lastWhere(
      (s) => state.progress >= s.$1,
      orElse: () => steps.first,
    );

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Animated progress ring
            SizedBox(
              width: 120,
              height: 120,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  CircularProgressIndicator(
                    value: state.progress,
                    strokeWidth: 4,
                    backgroundColor: AppColors.border,
                    valueColor: const AlwaysStoppedAnimation(AppColors.accent),
                  ),
                  Icon(currentStep.$3, color: AppColors.accent, size: 40),
                ],
              ),
            ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 1500.ms),

            const SizedBox(height: 32),

            Text(
              currentStep.$2,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ).animate(key: ValueKey(currentStep.$2)).fadeIn().slideY(begin: 0.2),

            const SizedBox(height: 12),

            Text(
              '${(state.progress * 100).toInt()}% complete',
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),

            const SizedBox(height: 32),

            // Step indicators
            ...steps.map((step) {
              final done = state.progress >= step.$1;
              final active = currentStep == step;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Icon(
                      done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                      color: done ? AppColors.success : AppColors.textMuted,
                      size: 18,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      step.$2,
                      style: TextStyle(
                        color: active ? AppColors.textPrimary : done ? AppColors.textSecondary : AppColors.textMuted,
                        fontSize: 13,
                        fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// DONE
// ─────────────────────────────────────────────

class _DoneView extends StatelessWidget {
  final ScanState state;
  final VoidCallback onView;
  final VoidCallback onScanAnother;

  const _DoneView({required this.state, required this.onView, required this.onScanAnother});

  @override
  Widget build(BuildContext context) {
    final waybill = state.result!;
    final hasErrors = waybill.openMismatchCount > 0;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: hasErrors ? AppColors.error.withValues(alpha: 0.1) : AppColors.success.withValues(alpha: 0.1),
              shape: BoxShape.circle,
              border: Border.all(
                color: hasErrors ? AppColors.error.withValues(alpha: 0.4) : AppColors.success.withValues(alpha: 0.4),
                width: 2,
              ),
            ),
            child: Icon(
              hasErrors ? Icons.warning_amber_rounded : Icons.check_circle_rounded,
              color: hasErrors ? AppColors.error : AppColors.success,
              size: 44,
            ),
          ).animate().scale(begin: const Offset(0, 0), duration: 500.ms, curve: Curves.elasticOut),

          const SizedBox(height: 24),

          Text(
            hasErrors ? 'Mismatches detected!' : 'Document looks good!',
            style: TextStyle(
              color: hasErrors ? AppColors.error : AppColors.success,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ).animate().fadeIn(delay: 300.ms),

          const SizedBox(height: 8),

          Text(
            hasErrors
                ? '${waybill.openMismatchCount} issue${waybill.openMismatchCount > 1 ? 's' : ''} need fixing before border crossing'
                : 'Document is ready for border crossing',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 14),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 400.ms),

          const SizedBox(height: 32),

          // Summary
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _summaryRow('Cargo', waybill.extractedData?.cargoName ?? '-'),
                _summaryRow('Weight', '${waybill.extractedData?.weight ?? '-'} ${waybill.extractedData?.weightUnit ?? 'kg'}'),
                _summaryRow('Quantity', '${waybill.extractedData?.quantity ?? '-'}'),
                _summaryRow('Mismatches', '${waybill.openMismatchCount}'),
              ],
            ),
          ).animate().fadeIn(delay: 500.ms),

          const SizedBox(height: 32),

          GradientButton(
            label: hasErrors ? 'Fix Mismatches' : 'View Document',
            onPressed: onView,
            icon: hasErrors ? Icons.build_rounded : Icons.visibility_outlined,
          ).animate().fadeIn(delay: 600.ms),

          const SizedBox(height: 12),

          OutlinedButton.icon(
            onPressed: onScanAnother,
            icon: const Icon(Icons.document_scanner_rounded, size: 18),
            label: const Text('Scan Another'),
          ).animate().fadeIn(delay: 650.ms),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(label, style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
          const Spacer(),
          Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// ERROR
// ─────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;

  const _ErrorView({required this.error, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppColors.error, size: 64)
              .animate().shake(duration: 500.ms),
          const SizedBox(height: 24),
          const Text(
            'Processing failed',
            style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          GradientButton(label: 'Try Again', onPressed: onRetry, icon: Icons.refresh_rounded),
        ],
      ),
    );
  }
}

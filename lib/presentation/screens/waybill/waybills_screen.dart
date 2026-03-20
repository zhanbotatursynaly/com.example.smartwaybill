import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';

class WaybillsScreen extends ConsumerStatefulWidget {
  const WaybillsScreen({super.key});

  @override
  ConsumerState<WaybillsScreen> createState() => _WaybillsScreenState();
}

class _WaybillsScreenState extends ConsumerState<WaybillsScreen> {
  String? _selectedFilter;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(waybillListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Waybills'),
        actions: [
          IconButton(
            icon: const Icon(Icons.document_scanner_rounded, color: AppColors.accent),
            onPressed: () => context.go('/scan'),
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter chips
          SizedBox(
            height: 50,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              children: [
                _filterChip(null, 'All'),
                const SizedBox(width: 8),
                _filterChip('ready', 'Ready'),
                const SizedBox(width: 8),
                _filterChip('error', 'Errors'),
                const SizedBox(width: 8),
                _filterChip('draft', 'Draft'),
                const SizedBox(width: 8),
                _filterChip('fixed', 'Fixed'),
              ],
            ),
          ),

          Expanded(
            child: RefreshIndicator(
              color: AppColors.accent,
              backgroundColor: AppColors.surface,
              onRefresh: () => ref.read(waybillListProvider.notifier).load(status: _selectedFilter),
              child: state.isLoading && state.waybills.isEmpty
                  ? const Center(child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2))
                  : state.error != null && state.waybills.isEmpty
                      ? ErrorView(
                          message: state.error!,
                          onRetry: () => ref.read(waybillListProvider.notifier).load(status: _selectedFilter),
                        )
                      : state.waybills.isEmpty
                          ? const _EmptyWaybills()
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                              itemCount: state.waybills.length + (state.hasMore ? 1 : 0),
                              itemBuilder: (ctx, i) {
                                if (i >= state.waybills.length) {
                                  ref.read(waybillListProvider.notifier).loadMore();
                                  return const Padding(
                                    padding: EdgeInsets.all(16),
                                    child: Center(child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2)),
                                  );
                                }
                                final w = state.waybills[i];
                                return WaybillCard(
                                  waybill: w,
                                  onTap: () => context.go('/waybills/${w.id}'),
                                );
                              },
                            ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String? value, String label) {
    final isSelected = _selectedFilter == value;
    return GestureDetector(
      onTap: () {
        setState(() => _selectedFilter = value);
        ref.read(waybillListProvider.notifier).load(status: value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.accent : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.accent : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.primary : AppColors.textSecondary,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

class _EmptyWaybills extends StatelessWidget {
  const _EmptyWaybills();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_outlined, color: AppColors.textMuted, size: 56),
          const SizedBox(height: 16),
          const Text('No waybills found', style: TextStyle(color: AppColors.textSecondary, fontSize: 16, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          const Text('Scan a document to add it here', style: TextStyle(color: AppColors.textMuted, fontSize: 13)),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => GoRouter.of(context).go('/scan'),
            icon: const Icon(Icons.document_scanner_rounded, size: 18),
            label: const Text('Scan Document'),
          ),
        ],
      ),
    );
  }
}

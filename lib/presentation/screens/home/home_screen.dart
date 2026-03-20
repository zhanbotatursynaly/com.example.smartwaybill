import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_theme.dart';
import '../../providers/providers.dart';
import '../../widgets/widgets.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    final statsAsync = ref.watch(dashboardStatsProvider);
    final waybillState = ref.watch(waybillListProvider);

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.accent,
          backgroundColor: AppColors.surface,
          onRefresh: () async {
            // Use the returned future result so analyzer doesn't complain about unused_result.
            final _ = await ref.refresh(dashboardStatsProvider.future);
            // No need to use refreshedDashboard value directly; side effects are enough.
            await ref.read(waybillListProvider.notifier).load();
          },
          child: CustomScrollView(
            slivers: [
              // Header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Good ${_greeting()}, 👋',
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                user?.name ?? 'User',
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ).animate().fadeIn().slideX(begin: -0.1),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => context.go('/profile'),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: const BoxDecoration(
                                gradient: AppColors.accentGradient,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  (user?.name ?? 'U').substring(0, 1).toUpperCase(),
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                  ),
                                ),
                              ),
                            ),
                          ).animate().fadeIn().slideX(begin: 0.1),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Scan CTA
                      GestureDetector(
                        onTap: () => context.go('/scan'),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: AppColors.accentGradient,
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.accent.withValues(alpha: 0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(Icons.document_scanner_rounded, color: AppColors.primary, size: 26),
                              ),
                              const SizedBox(width: 16),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Scan Document',
                                      style: TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 17,
                                      ),
                                    ),
                                    SizedBox(height: 3),
                                    Text(
                                      'CMR / TTN — AI extraction + compare',
                                      style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w400),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward_ios_rounded, color: AppColors.primary, size: 16),
                            ],
                          ),
                        ),
                      ).animate().fadeIn(delay: 100.ms).scale(begin: const Offset(0.97, 0.97)),
                    ],
                  ),
                ),
              ),

              // Stats
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  child: statsAsync.when(
                    data: (stats) => GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.4,
                      children: [
                        StatCard(
                          label: 'Total Documents',
                          value: '${stats.total}',
                          color: AppColors.info,
                          icon: Icons.folder_outlined,
                        ),
                        StatCard(
                          label: 'Ready for Border',
                          value: '${stats.ready}',
                          color: AppColors.success,
                          icon: Icons.check_circle_outline,
                        ),
                        StatCard(
                          label: 'Errors Found',
                          value: '${stats.errors}',
                          color: AppColors.error,
                          icon: Icons.error_outline,
                        ),
                        StatCard(
                          label: 'Success Rate',
                          value: '${stats.successRate.toStringAsFixed(0)}%',
                          color: AppColors.warning,
                          icon: Icons.trending_up_rounded,
                        ),
                      ],
                    ).animate().fadeIn(delay: 200.ms),
                    loading: () => _statsShimmer(),
                    error: (e, _) => const SizedBox.shrink(),
                  ),
                ),
              ),

              // Recent docs header
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 14),
                  child: Row(
                    children: [
                      const Text(
                        'Recent Documents',
                        style: TextStyle(color: AppColors.textPrimary, fontSize: 17, fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => context.go('/waybills'),
                        child: const Text('View all', style: TextStyle(color: AppColors.accent, fontSize: 13)),
                      ),
                    ],
                  ),
                ),
              ),

              // Waybill list
              if (waybillState.isLoading && waybillState.waybills.isEmpty)
                const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2)),
                )
              else if (waybillState.error != null && waybillState.waybills.isEmpty)
                SliverFillRemaining(
                  child: ErrorView(
                    message: waybillState.error!,
                    onRetry: () => ref.read(waybillListProvider.notifier).load(),
                  ),
                )
              else if (waybillState.waybills.isEmpty)
                const SliverFillRemaining(child: _EmptyState())
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (ctx, i) {
                        if (i >= 5) return null; // Show only last 5 on home
                        final w = waybillState.waybills[i];
                        return WaybillCard(
                          waybill: w,
                          onTap: () => context.go('/waybills/${w.id}'),
                        );
                      },
                      childCount: waybillState.waybills.take(5).length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'morning';
    if (hour < 17) return 'afternoon';
    return 'evening';
  }

  Widget _statsShimmer() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.4,
      children: List.generate(4, (_) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
          ),
        );
      }),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: AppColors.surfaceLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.inbox_outlined, color: AppColors.textMuted, size: 36),
          ),
          const SizedBox(height: 16),
          const Text(
            'No documents yet',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 15, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 6),
          const Text(
            'Scan your first CMR or TTN document\nto get started',
            style: TextStyle(color: AppColors.textMuted, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

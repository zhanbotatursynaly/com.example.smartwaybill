import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../auth/domain/auth_models.dart';
import '../auth/presentation/bloc/auth_bloc.dart';
import '../waybills/domain/waybill_models.dart';
import '../waybills/presentation/bloc/waybill_bloc.dart';
import '../waybills/presentation/pages/waybill_detail_page.dart';
import '../waybills/presentation/widgets/waybill_card.dart';

class DashboardPage extends StatefulWidget {
  final UserModel user;
  const DashboardPage({super.key, required this.user});
  @override State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  void initState() {
    super.initState();
    context.read<WaybillBloc>().add(WaybillsLoadRequested());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocBuilder<WaybillBloc, WaybillState>(
          builder: (context, state) {
            final waybills = state is WaybillsLoadSuccess ? state.waybills : <WaybillModel>[];
            final total = waybills.length;
            final ready = waybills.where((w) => w.status == WaybillStatus.ready).length;
            final issues = waybills.where((w) => w.status == WaybillStatus.mismatch).length;
            final waybillBloc = context.read<WaybillBloc>();

            return RefreshIndicator(
              color: AppColors.primary,
              backgroundColor: AppColors.surfaceElevated,
              onRefresh: () async => waybillBloc.add(WaybillsLoadRequested()),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('Good ${_greeting()},', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                        Text(widget.user.name.split(' ').first,
                          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                      ])),
                      GestureDetector(
                        onTap: () => _showProfileSheet(context),
                        child: Container(
                          width: 44, height: 44,
                          decoration: const BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            shape: BoxShape.circle,
                          ),
                          child: Center(child: Text(widget.user.initials,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.black))),
                        ),
                      ),
                    ]),
                    const SizedBox(height: 24),

                    // Alert banner (if issues)
                    if (issues > 0) ...[
                      _AlertBanner(count: issues),
                      const SizedBox(height: 16),
                    ],

                    // Stats grid
                    Row(children: [
                      Expanded(child: _StatCard(label: 'Total', value: '$total', icon: Icons.description_outlined, color: AppColors.secondary)),
                      const SizedBox(width: 10),
                      Expanded(child: _StatCard(label: 'Ready', value: '$ready', icon: Icons.check_circle_outline, color: AppColors.success)),
                      const SizedBox(width: 10),
                      Expanded(child: _StatCard(label: 'Issues', value: '$issues', icon: Icons.warning_amber_outlined, color: AppColors.error)),
                    ]),
                    const SizedBox(height: 24),

                    // Completion bar
                    if (total > 0) ...[
                      Row(children: [
                        const Text('Readiness', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                        const Spacer(),
                        Text('${total == 0 ? 0 : ((ready / total) * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.primary)),
                      ]),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: total == 0 ? 0 : ready / total,
                          backgroundColor: AppColors.border,
                          valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                          minHeight: 6,
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],

                    // Recent waybills
                    Row(children: [
                      const Text('Recent Waybills', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                      const Spacer(),
                      if (waybills.length > 3)
                        GestureDetector(
                          onTap: () {},
                          child: const Text('See all →', style: TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w600)),
                        ),
                    ]),
                    const SizedBox(height: 12),

                    if (state is WaybillLoading)
                      ...List.generate(3, (_) => _ShimmerCard())
                    else if (waybills.isEmpty)
                      _NoWaybillsHint()
                    else
                      ...waybills.take(5).map((w) => WaybillCard(
                        waybill: w,
                        onTap: () => Navigator.push(context, MaterialPageRoute(
                          builder: (_) => WaybillDetailPage(waybill: w),
                        )).then((_) {
                          if (mounted) waybillBloc.add(WaybillsLoadRequested());
                        }),
                      )),

                    const SizedBox(height: 80),
                  ],
                ),
              ),
            );
          },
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

  void _showProfileSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 20),
            Container(
              width: 64, height: 64,
              decoration: const BoxDecoration(gradient: AppColors.primaryGradient, shape: BoxShape.circle),
              child: Center(child: Text(widget.user.initials,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: Colors.black))),
            ),
            const SizedBox(height: 12),
            Text(widget.user.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            Text(widget.user.email, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            if (widget.user.role != null) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(widget.user.role!.toUpperCase(),
                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: 1)),
              ),
            ],
            const SizedBox(height: 28),
            const Divider(color: AppColors.border),
            ListTile(
              leading: const Icon(Icons.logout, color: AppColors.error, size: 20),
              title: const Text('Log Out', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.w600)),
              onTap: () {
                Navigator.pop(context);
                context.read<AuthBloc>().add(AuthLogoutRequested());
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  final int count;
  const _AlertBanner({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        const Icon(Icons.warning_amber, color: AppColors.error, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(
          '$count waybill${count > 1 ? "s have" : " has"} mismatches! Fix before border crossing.',
          style: const TextStyle(fontSize: 13, color: AppColors.error, fontWeight: FontWeight.w600),
        )),
        const Icon(Icons.arrow_forward_ios, size: 13, color: AppColors.error),
      ]),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(height: 8),
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
      ]),
    );
  }
}

class _ShimmerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 90,
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16)),
    );
  }
}

class _NoWaybillsHint extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(children: [
        Icon(Icons.add_circle_outline, size: 36, color: AppColors.textMuted),
        SizedBox(height: 12),
        Text('No waybills yet', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        SizedBox(height: 6),
        Text('Tap the Scan tab to create your first waybill', style: TextStyle(fontSize: 13, color: AppColors.textSecondary), textAlign: TextAlign.center),
      ]),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../auth/domain/auth_models.dart';
import '../../auth/presentation/bloc/auth_bloc.dart';
import '../../waybills/domain/waybill_models.dart';
import '../../waybills/presentation/bloc/waybill_bloc.dart';
import '../../waybills/presentation/pages/waybill_list_page.dart';
import '../../scan/presentation/scan_page.dart';

class DashboardPage extends StatefulWidget {
  final UserModel user;
  const DashboardPage({super.key, required this.user});
  @override State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    context.read<WaybillBloc>().add(WaybillsLoaded());
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeTab(user: widget.user),
      const WaybillListPage(),
      _ProfileTab(user: widget.user),
    ];
    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: _BottomNav(
        currentIndex: _currentIndex,
        onTabTap: (i) => setState(() => _currentIndex = i),
        onScanTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanPage())),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTabTap;
  final VoidCallback onScanTap;
  const _BottomNav({required this.currentIndex, required this.onTabTap, required this.onScanTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              _NavItem(icon: Icons.home_outlined, activeIcon: Icons.home_rounded, label: 'Home', isActive: currentIndex == 0, onTap: () => onTabTap(0)),
              _NavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long, label: 'Waybills', isActive: currentIndex == 1, onTap: () => onTabTap(1)),
              Expanded(
                child: GestureDetector(
                  onTap: onScanTap,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 50, height: 50,
                        decoration: const BoxDecoration(gradient: AppColors.primaryGradient, shape: BoxShape.circle),
                        child: const Icon(Icons.document_scanner, color: Colors.black, size: 24),
                      ),
                    ],
                  ),
                ),
              ),
              _NavItem(icon: Icons.person_outline, activeIcon: Icons.person, label: 'Profile', isActive: currentIndex == 2, onTap: () => onTabTap(2)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon, activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;
  const _NavItem({required this.icon, required this.activeIcon, required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isActive ? activeIcon : icon, color: isActive ? AppColors.primary : AppColors.textMuted, size: 22),
            const SizedBox(height: 3),
            Text(label, style: TextStyle(fontSize: 10, color: isActive ? AppColors.primary : AppColors.textMuted, fontWeight: isActive ? FontWeight.w600 : FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}

// ── Home Tab ──────────────────────────────────────────────────
class _HomeTab extends StatelessWidget {
  final UserModel user;
  const _HomeTab({required this.user});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(child: _buildHeader(context)),
          SliverToBoxAdapter(child: _QuickScanBanner()),
          SliverToBoxAdapter(child: _StatsRow()),
          SliverToBoxAdapter(child: _RecentWaybills()),
          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final h = DateTime.now().hour;
    final greeting = h < 12 ? 'morning' : h < 17 ? 'afternoon' : 'evening';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Good $greeting,', style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                Text(user.name.split(' ').first, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
              ],
            ),
          ),
          Container(
            width: 44, height: 44,
            decoration: const BoxDecoration(gradient: AppColors.primaryGradient, shape: BoxShape.circle),
            child: Center(child: Text(user.initials, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.black))),
          ),
        ],
      ),
    );
  }
}

class _QuickScanBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: GestureDetector(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScanPage())),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(20)),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Scan Document', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Colors.black)),
                    const SizedBox(height: 4),
                    Text('Upload CMR/TTN to detect mismatches', style: TextStyle(fontSize: 13, color: Colors.black.withValues(alpha: 0.7))),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
                      child: const Text('Start Scan →', style: TextStyle(fontWeight: FontWeight.w700, color: Colors.black, fontSize: 13)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.document_scanner, size: 64, color: Colors.black26),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<WaybillBloc, WaybillState>(
      builder: (context, state) {
        final ws = state is WaybillsLoadSuccess ? state.waybills : <WaybillModel>[];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              _StatCard('Total', '${ws.length}', AppColors.secondary),
              const SizedBox(width: 10),
              _StatCard('Ready', '${ws.where((w) => w.status == WaybillStatus.ready).length}', AppColors.success),
              const SizedBox(width: 10),
              _StatCard('Errors', '${ws.where((w) => w.status == WaybillStatus.mismatch).length}', AppColors.error),
            ],
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final Color color;
  const _StatCard(this.label, this.value, this.color);

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}

class _RecentWaybills extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Recent Waybills', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          const SizedBox(height: 12),
          BlocBuilder<WaybillBloc, WaybillState>(
            builder: (context, state) {
              if (state is WaybillLoading) {
                return const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator(color: AppColors.primary)));
              }
              final ws = state is WaybillsLoadSuccess ? state.waybills.take(5).toList() : <WaybillModel>[];
              if (ws.isEmpty) return _EmptyState();
              return Column(children: ws.map((w) => _WaybillTile(w)).toList());
            },
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: Column(
        children: [
          Container(width: 60, height: 60, decoration: const BoxDecoration(color: AppColors.surfaceElevated, shape: BoxShape.circle),
            child: const Icon(Icons.receipt_long_outlined, color: AppColors.textMuted, size: 28)),
          const SizedBox(height: 16),
          const Text('No waybills yet', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text('Scan a document to get started', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}

class _WaybillTile extends StatelessWidget {
  final WaybillModel w;
  const _WaybillTile(this.w);

  Color get _color {
    switch (w.status) {
      case WaybillStatus.ready: return AppColors.success;
      case WaybillStatus.mismatch: return AppColors.error;
      case WaybillStatus.fixed: return AppColors.warning;
      default: return AppColors.textSecondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border)),
      child: Row(
        children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: _color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(10)),
            child: Icon(w.status == WaybillStatus.ready ? Icons.check_circle : Icons.warning_rounded, color: _color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(w.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                Text(w.paperData?.cargoName ?? '—', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: _color.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
            child: Text(w.status.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _color)),
          ),
        ],
      ),
    );
  }
}

// ── Profile Tab ───────────────────────────────────────────────
class _ProfileTab extends StatelessWidget {
  final UserModel user;
  const _ProfileTab({required this.user});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 20),
            Container(
              width: 80, height: 80,
              decoration: const BoxDecoration(gradient: AppColors.primaryGradient, shape: BoxShape.circle),
              child: Center(child: Text(user.initials, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: Colors.black))),
            ),
            const SizedBox(height: 16),
            Text(user.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            const SizedBox(height: 4),
            Text(user.email, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
            if (user.role != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
                child: Text(user.role!.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary, letterSpacing: 1)),
              ),
            ],
            const SizedBox(height: 32),
            _menu(Icons.notifications_outlined, 'Notifications', () {}),
            _menu(Icons.language, 'Language', () {}),
            _menu(Icons.help_outline, 'Help & Support', () {}),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => context.read<AuthBloc>().add(AuthLogoutRequested()),
                icon: const Icon(Icons.logout, color: AppColors.error, size: 18),
                label: const Text('Sign Out', style: TextStyle(color: AppColors.error)),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: AppColors.error),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menu(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(color: AppColors.card, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border)),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 20),
            const SizedBox(width: 14),
            Expanded(child: Text(label, style: const TextStyle(fontSize: 14, color: AppColors.textPrimary))),
            const Icon(Icons.chevron_right, color: AppColors.textMuted, size: 18),
          ],
        ),
      ),
    );
  }
}

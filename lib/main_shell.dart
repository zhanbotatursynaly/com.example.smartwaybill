import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/domain/auth_models.dart';
import 'features/dashboard/dashboard_page.dart';
import 'features/waybills/presentation/pages/waybills_list_page.dart';
import 'features/waybills/presentation/pages/create_waybill_page.dart';

class MainShell extends StatefulWidget {
  final UserModel user;
  const MainShell({super.key, required this.user});
  @override State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      DashboardPage(user: widget.user),
      const WaybillsListPage(),
      const _ScanShortcutPage(),
      const _ProfileStubPage(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (i) {
            if (i == 2) {
              // Scan tab → navigate to create
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateWaybillPage()));
            } else {
              setState(() => _selectedIndex = i);
            }
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textMuted,
          selectedFontSize: 11,
          unselectedFontSize: 11,
          items: [
            const BottomNavigationBarItem(icon: Icon(Icons.dashboard_outlined), activeIcon: Icon(Icons.dashboard), label: 'Dashboard'),
            const BottomNavigationBarItem(icon: Icon(Icons.list_alt_outlined), activeIcon: Icon(Icons.list_alt), label: 'Waybills'),
            BottomNavigationBarItem(
              icon: Container(
                width: 44, height: 44,
                decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.add, color: Colors.black, size: 22),
              ),
              label: 'Scan',
            ),
            const BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}

class _ScanShortcutPage extends StatelessWidget {
  const _ScanShortcutPage();
  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _ProfileStubPage extends StatelessWidget {
  const _ProfileStubPage();
  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppColors.background,
      body: Center(child: Text('Profile — coming soon', style: TextStyle(color: AppColors.textSecondary))),
    );
  }
}

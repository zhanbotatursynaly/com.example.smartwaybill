import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/theme/app_theme.dart';
import '../../bloc/dashboard/dashboard_cubit.dart';
import '../../bloc/deliveries/deliveries_cubit.dart';
import '../../bloc/notifications/notifications_cubit.dart';
import '../../bloc/reports/reports_cubit.dart';
import '../tabs/dashboard_tab.dart';
import '../tabs/deliveries_tab.dart';
import '../tabs/notifications_tab.dart';
import '../tabs/profile_tab.dart';
import '../tabs/reports_tab.dart';
import '../widgets/brand_logo.dart';

class AppShellPage extends StatefulWidget {
  const AppShellPage({super.key});

  @override
  State<AppShellPage> createState() => _AppShellPageState();
}

class _AppShellPageState extends State<AppShellPage> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    const pages = [
      DashboardTab(),
      ReportsTab(),
      DeliveriesTab(),
      NotificationsTab(),
      ProfileTab(),
    ];

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const BrandLogo(fontSize: 26, compact: true),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: KeyedSubtree(key: ValueKey(_index), child: pages[_index]),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: BottomNavigationBar(
          currentIndex: _index,
          onTap: (value) {
            setState(() => _index = value);
            switch (value) {
              case 0:
                context.read<DashboardCubit>().load();
                break;
              case 1:
                context.read<ReportsCubit>().load();
                break;
              case 2:
                context.read<DeliveriesCubit>().load();
                break;
              case 3:
                context.read<NotificationsCubit>().load();
                break;
              case 4:
                break;
            }
          },
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textSecondary,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), activeIcon: Icon(Icons.receipt_long), label: 'Reports'),
            BottomNavigationBarItem(icon: Icon(Icons.inventory_2_outlined), activeIcon: Icon(Icons.inventory_2), label: 'Deliveries'),
            BottomNavigationBarItem(icon: Icon(Icons.notifications_none), activeIcon: Icon(Icons.notifications), label: 'Notifications'),
            BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}

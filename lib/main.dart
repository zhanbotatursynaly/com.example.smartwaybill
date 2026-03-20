import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'app/bloc/auth/auth_bloc.dart';
import 'app/bloc/auth/auth_cubit.dart';
import 'app/bloc/auth/auth_state.dart';
import 'app/bloc/dashboard/dashboard_cubit.dart';
import 'app/bloc/deliveries/deliveries_cubit.dart';
import 'app/bloc/notifications/notifications_cubit.dart';
import 'app/bloc/reports/reports_cubit.dart';
import 'app/data/repositories/auth_repository.dart';
import 'app/data/repositories/notification_repository.dart';
import 'app/data/repositories/shipment_repository.dart';
import 'app/data/services/ai_module_service.dart';
import 'app/view/auth/login_page.dart';
import 'app/view/shell/app_shell_page.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? startupError;
  try {
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

    const useFirebaseEmulator = bool.fromEnvironment('USE_FIREBASE_EMULATOR', defaultValue: false);
    if (useFirebaseEmulator) {
      const hostFromEnv = String.fromEnvironment('FIREBASE_EMULATOR_HOST', defaultValue: '');
      final host = hostFromEnv.isNotEmpty
          ? hostFromEnv
          : (kIsWeb
              ? '127.0.0.1'
              : defaultTargetPlatform == TargetPlatform.android
                  ? '10.0.2.2'
                  : '127.0.0.1');

      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    }

    FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
  } catch (e) {
    startupError = e.toString();
  }

  runApp(SmartWaybillApp(startupError: startupError));
}

class SmartWaybillApp extends StatelessWidget {
  final String? startupError;
  const SmartWaybillApp({super.key, this.startupError});

  @override
  Widget build(BuildContext context) {
    if (startupError != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: _StartupErrorPage(error: startupError!),
      );
    }

    final authRepository = AppAuthRepository();
    final shipmentRepository = ShipmentRepository();
    final notificationRepository = NotificationRepository();
    final aiService = AIModuleService();

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: authRepository),
        RepositoryProvider.value(value: shipmentRepository),
        RepositoryProvider.value(value: notificationRepository),
        RepositoryProvider.value(value: aiService),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthCubit>(create: (_) => AuthBloc(authRepository)..hydrate()),
          BlocProvider(create: (_) => DashboardCubit(shipmentRepository, aiService)),
          BlocProvider(create: (_) => ReportsCubit(shipmentRepository)),
          BlocProvider(create: (_) => DeliveriesCubit(shipmentRepository)),
          BlocProvider(create: (_) => NotificationsCubit(notificationRepository)),
        ],
        child: MaterialApp(
          title: 'SmartWaybill',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          scrollBehavior: const _NoStretchScrollBehavior(),
          home: const _AuthGate(),
        ),
      ),
    );
  }
}

class _NoStretchScrollBehavior extends MaterialScrollBehavior {
  const _NoStretchScrollBehavior();

  @override
  Widget buildOverscrollIndicator(BuildContext context, Widget child, ScrollableDetails details) {
    return child;
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state.isLoading && state.user == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: AppColors.primary)),
          );
        }

        if (state.isAuthenticated) {
          return const AppShellPage();
        }

        if (FirebaseAuth.instance.currentUser != null) {
          return const AppShellPage();
        }

        return const LoginPage();
      },
    );
  }
}

class _StartupErrorPage extends StatelessWidget {
  final String error;
  const _StartupErrorPage({required this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Startup Error', style: TextStyle(color: AppColors.error, fontSize: 26, fontWeight: FontWeight.w900)),
              const SizedBox(height: 10),
              const Text(
                'Firebase initialization failed. Verify firebase_options.dart for your current platform. '
                'This project is configured for Android/Web; iOS simulator requires Firebase iOS setup.',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              Text(error, style: const TextStyle(color: AppColors.textPrimary)),
            ],
          ),
        ),
      ),
    );
  }
}

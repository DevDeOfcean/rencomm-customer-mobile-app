import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/di/injection_container.dart';
import 'core/routes/app_routes_list.dart';
import 'core/theme/app_theme.dart';
import 'core/network/api_client.dart';
import 'data/repositories/notification_repository.dart';
import 'presentation/blocs/auth/auth_bloc.dart';
import 'presentation/blocs/auth/auth_event.dart';
import 'presentation/blocs/dashboard/dashboard_bloc.dart';
import 'presentation/blocs/notification/notification_bloc.dart';

import 'presentation/blocs/settings/settings_bloc.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();

  runApp(const RencommCustomerApp());
}

class RencommCustomerApp extends StatelessWidget {
  const RencommCustomerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => getIt<AuthBloc>()..add(const AuthCheckRequested()),
        ),
        BlocProvider(
          create: (_) => getIt<DashboardBloc>(),
        ),
        BlocProvider(
          create: (_) => NotificationBloc(
            NotificationRepository(getIt<ApiClient>()),
          )..add(const LoadNotifications()),
        ),
        BlocProvider(
          create: (_) => SettingsBloc(),
        ),
      ],
      child: BlocBuilder<SettingsBloc, SettingsState>(
        builder: (context, settingsState) {
          return MaterialApp(
            title: 'Rencomm Customer',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: settingsState.themeMode,
            locale: settingsState.locale,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            initialRoute: AppRoutesList.initialRoute,
            routes: AppRoutesList.routes,
          );
        },
      ),
    );
  }
}
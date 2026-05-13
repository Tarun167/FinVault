import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'data/database/app_database.dart';
import 'presentation/auth/bloc/auth_bloc.dart';

/// Global database instance — single source of truth for all screens
late final AppDatabase globalDb;

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock to portrait mode
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Transparent status bar
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ),
  );

  globalDb = AppDatabase();
  final authBloc = AuthBloc()..add(AuthCheckStatus());

  runApp(FinVaultApp(db: globalDb, authBloc: authBloc));
}

class FinVaultApp extends StatelessWidget {
  final AppDatabase db;
  final AuthBloc authBloc;

  const FinVaultApp({super.key, required this.db, required this.authBloc});

  @override
  Widget build(BuildContext context) {
    final router = createRouter(authBloc, db);

    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: authBloc),
      ],
      child: MaterialApp.router(
        title: 'FinVault',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.dark,
        routerConfig: router,
      ),
    );
  }
}

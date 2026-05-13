import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../data/database/app_database.dart';
import '../../presentation/auth/bloc/auth_bloc.dart';
import '../../presentation/auth/screens/auth_screen.dart';
import '../../presentation/dashboard/bloc/dashboard_bloc.dart';
import '../../presentation/dashboard/screens/dashboard_screen.dart';
import '../../presentation/transactions/bloc/transaction_form_bloc.dart';
import '../../presentation/transactions/screens/new_transaction_screen.dart';
import '../../presentation/transactions/screens/transactions_list_screen.dart';
import '../../presentation/reports/screens/reports_screen.dart';
import '../../presentation/settings/screens/settings_screen.dart';

GoRouter createRouter(AuthBloc authBloc, AppDatabase db) {
  // Persistent DashboardBloc with reactive stream subscription
  // — auto-refreshes when ANY transaction changes in the database
  final dashboardBloc = DashboardBloc(db: db)..add(DashboardLoad());

  return GoRouter(
    initialLocation: '/auth',
    refreshListenable: _AuthNotifier(authBloc),
    redirect: (context, state) {
      final authState = authBloc.state;
      final isAuth = authState.screen == AuthScreen.authenticated;
      final isOnAuth = state.matchedLocation == '/auth';

      if (!isAuth && !isOnAuth) return '/auth';
      if (isAuth && isOnAuth) return '/dashboard';
      return null;
    },
    routes: [
      GoRoute(
        path: '/auth',
        builder: (context, state) => BlocProvider.value(
          value: authBloc,
          child: const AuthPage(),
        ),
      ),
      GoRoute(
        path: '/dashboard',
        builder: (context, state) => BlocProvider.value(
          value: dashboardBloc,
          child: const DashboardScreen(),
        ),
      ),
      GoRoute(
        path: '/new-transaction',
        builder: (context, state) => BlocProvider(
          create: (_) => TransactionFormBloc(db: db),
          child: const NewTransactionScreen(),
        ),
      ),
      GoRoute(
        path: '/edit-transaction/:id',
        builder: (context, state) {
          final id = int.parse(state.pathParameters['id']!);
          return BlocProvider(
            create: (_) => TransactionFormBloc(db: db),
            child: NewTransactionScreen(editId: id),
          );
        },
      ),
      GoRoute(
        path: '/transactions',
        builder: (context, state) => TransactionsListScreen(db: db),
      ),
      GoRoute(
        path: '/reports',
        builder: (context, state) => ReportsScreen(db: db),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => SettingsScreen(db: db),
      ),
    ],
  );
}

class _AuthNotifier extends ChangeNotifier {
  _AuthNotifier(AuthBloc bloc) {
    bloc.stream.listen((_) => notifyListeners());
  }
}

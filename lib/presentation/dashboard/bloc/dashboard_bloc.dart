import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/database/app_database.dart';

// ── Events ──

abstract class DashboardEvent extends Equatable {
  const DashboardEvent();
  @override
  List<Object?> get props => [];
}

class DashboardLoad extends DashboardEvent {}

class DashboardRefresh extends DashboardEvent {}

class DashboardDateRangeChanged extends DashboardEvent {
  final DateTime start;
  final DateTime end;
  const DashboardDateRangeChanged(this.start, this.end);
  @override
  List<Object?> get props => [start, end];
}

/// Internal event fired when the database stream detects a change
class _DashboardDataChanged extends DashboardEvent {}

// ── State ──

class DashboardState extends Equatable {
  final bool isLoading;
  final double totalIncome;
  final double totalExpense;
  final double balance;
  final List<Transaction> recentTransactions;
  final List<Category> categories;
  final Map<int, double> categoryExpenseTotals;
  final Map<int, double> categoryIncomeTotals;
  final List<Map<String, dynamic>> dailyTotals;
  final List<Map<String, dynamic>> monthlyTotals;
  final DateTime periodStart;
  final DateTime periodEnd;
  final String? error;
  /// Incrementing counter to force Equatable to see each refresh as new state
  final int refreshCounter;

  const DashboardState({
    this.isLoading = true,
    this.totalIncome = 0,
    this.totalExpense = 0,
    this.balance = 0,
    this.recentTransactions = const [],
    this.categories = const [],
    this.categoryExpenseTotals = const {},
    this.categoryIncomeTotals = const {},
    this.dailyTotals = const [],
    this.monthlyTotals = const [],
    required this.periodStart,
    required this.periodEnd,
    this.error,
    this.refreshCounter = 0,
  });

  DashboardState copyWith({
    bool? isLoading,
    double? totalIncome,
    double? totalExpense,
    double? balance,
    List<Transaction>? recentTransactions,
    List<Category>? categories,
    Map<int, double>? categoryExpenseTotals,
    Map<int, double>? categoryIncomeTotals,
    List<Map<String, dynamic>>? dailyTotals,
    List<Map<String, dynamic>>? monthlyTotals,
    DateTime? periodStart,
    DateTime? periodEnd,
    String? error,
    int? refreshCounter,
  }) {
    return DashboardState(
      isLoading: isLoading ?? this.isLoading,
      totalIncome: totalIncome ?? this.totalIncome,
      totalExpense: totalExpense ?? this.totalExpense,
      balance: balance ?? this.balance,
      recentTransactions: recentTransactions ?? this.recentTransactions,
      categories: categories ?? this.categories,
      categoryExpenseTotals:
          categoryExpenseTotals ?? this.categoryExpenseTotals,
      categoryIncomeTotals:
          categoryIncomeTotals ?? this.categoryIncomeTotals,
      dailyTotals: dailyTotals ?? this.dailyTotals,
      monthlyTotals: monthlyTotals ?? this.monthlyTotals,
      periodStart: periodStart ?? this.periodStart,
      periodEnd: periodEnd ?? this.periodEnd,
      error: error,
      refreshCounter: refreshCounter ?? this.refreshCounter,
    );
  }

  @override
  List<Object?> get props => [
        isLoading, totalIncome, totalExpense, balance, recentTransactions,
        categories, categoryExpenseTotals, categoryIncomeTotals,
        dailyTotals, monthlyTotals, periodStart, periodEnd, error,
        refreshCounter,
      ];
}

// ── BLoC ──

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final AppDatabase db;
  StreamSubscription<List<Transaction>>? _txnSubscription;

  DashboardBloc({required this.db})
      : super(DashboardState(
          periodStart: DateTime(DateTime.now().year, DateTime.now().month, 1),
          periodEnd: DateTime.now(),
        )) {
    on<DashboardLoad>(_onLoad);
    on<DashboardRefresh>(_onSilentRefresh);
    on<DashboardDateRangeChanged>(_onDateRangeChanged);
    on<_DashboardDataChanged>(_onDataChanged);

    // ═══════════════════════════════════════════════════════
    // REACTIVE: Watch the transactions table.
    // Any insert/update/delete triggers a dashboard refresh.
    // ═══════════════════════════════════════════════════════
    _txnSubscription = db.watchAllTransactions().listen((_) {
      add(_DashboardDataChanged());
    });
  }

  /// Initial load — shows loading spinner
  Future<void> _onLoad(
      DashboardLoad event, Emitter<DashboardState> emit) async {
    emit(state.copyWith(isLoading: true));
    try {
      await _fetchData(emit);
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  /// Silent refresh — no loading spinner
  Future<void> _onSilentRefresh(
      DashboardRefresh event, Emitter<DashboardState> emit) async {
    try {
      await _fetchData(emit);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  /// Auto-triggered when database changes
  Future<void> _onDataChanged(
      _DashboardDataChanged event, Emitter<DashboardState> emit) async {
    try {
      await _fetchData(emit);
    } catch (e) {
      emit(state.copyWith(error: e.toString()));
    }
  }

  Future<void> _onDateRangeChanged(
      DashboardDateRangeChanged event, Emitter<DashboardState> emit) async {
    emit(state.copyWith(
      isLoading: true,
      periodStart: event.start,
      periodEnd: event.end,
    ));
    try {
      await _fetchData(emit);
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString()));
    }
  }

  /// ──────────────────────────────────────────────────────────
  /// KEY FIX: Always use DateTime.now() as the period end.
  ///
  /// Before, periodEnd was frozen at BLoC creation time.
  /// A transaction added at 23:39 would be EXCLUDED if the
  /// BLoC was created at 23:09, because isBetweenValues()
  /// used the stale periodEnd. Now we always use fresh time.
  /// ──────────────────────────────────────────────────────────
  Future<void> _fetchData(Emitter<DashboardState> emit) async {
    // Always use current month start → NOW for the query window
    final start = state.periodStart;
    final end = DateTime.now(); // ← THE FIX: fresh timestamp every fetch

    final categories = await db.getAllCategories();
    final recentTxns = await db.getRecentTransactions(limit: 10);
    final totalIncome = await db.getTotalByType('credit', start, end);
    final totalExpense = await db.getTotalByType('debit', start, end);
    final catExpTotals = await db.getCategoryTotals('debit', start, end);
    final catIncTotals = await db.getCategoryTotals('credit', start, end);
    final dailyTotals = await db.getDailyTotals(start, end);

    // Get monthly totals for last 6 months
    final sixMonthsAgo = DateTime(start.year, start.month - 5, 1);
    final monthlyTotals = await db.getMonthlyTotals(sixMonthsAgo, end);

    emit(state.copyWith(
      isLoading: false,
      periodEnd: end, // Update periodEnd to current time
      categories: categories,
      recentTransactions: recentTxns,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      balance: totalIncome - totalExpense,
      categoryExpenseTotals: catExpTotals,
      categoryIncomeTotals: catIncTotals,
      dailyTotals: dailyTotals,
      monthlyTotals: monthlyTotals,
      refreshCounter: state.refreshCounter + 1, // Force Equatable to see change
    ));
  }

  @override
  Future<void> close() {
    _txnSubscription?.cancel();
    return super.close();
  }
}

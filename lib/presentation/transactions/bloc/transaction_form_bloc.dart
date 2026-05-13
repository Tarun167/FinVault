import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:drift/drift.dart' as drift;
import '../../../data/database/app_database.dart';

// ── Events ──

abstract class TransactionEvent extends Equatable {
  const TransactionEvent();
  @override
  List<Object?> get props => [];
}

class TransactionLoadCategories extends TransactionEvent {}

class TransactionTypeChanged extends TransactionEvent {
  final String type; // 'credit' or 'debit'
  const TransactionTypeChanged(this.type);
  @override
  List<Object?> get props => [type];
}

class TransactionCategorySelected extends TransactionEvent {
  final int categoryId;
  const TransactionCategorySelected(this.categoryId);
  @override
  List<Object?> get props => [categoryId];
}

class TransactionDateChanged extends TransactionEvent {
  final DateTime date;
  const TransactionDateChanged(this.date);
  @override
  List<Object?> get props => [date];
}

class TransactionAmountChanged extends TransactionEvent {
  final String amount;
  const TransactionAmountChanged(this.amount);
  @override
  List<Object?> get props => [amount];
}

class TransactionDescriptionChanged extends TransactionEvent {
  final String description;
  const TransactionDescriptionChanged(this.description);
  @override
  List<Object?> get props => [description];
}

class TransactionPaymentModeChanged extends TransactionEvent {
  final String paymentMode;
  const TransactionPaymentModeChanged(this.paymentMode);
  @override
  List<Object?> get props => [paymentMode];
}

class TransactionSubmitted extends TransactionEvent {}

class TransactionLoadForEdit extends TransactionEvent {
  final int transactionId;
  const TransactionLoadForEdit(this.transactionId);
  @override
  List<Object?> get props => [transactionId];
}

// ── State ──

class TransactionFormState extends Equatable {
  final bool isLoading;
  final bool isSaving;
  final bool isSaved;
  final String type;
  final int? categoryId;
  final DateTime date;
  final String amount;
  final String description;
  final String paymentMode;
  final List<Category> categories;
  final int? editingId;
  final String? error;

  const TransactionFormState({
    this.isLoading = false,
    this.isSaving = false,
    this.isSaved = false,
    this.type = 'debit',
    this.categoryId,
    required this.date,
    this.amount = '',
    this.description = '',
    this.paymentMode = 'Cash',
    this.categories = const [],
    this.editingId,
    this.error,
  });

  TransactionFormState copyWith({
    bool? isLoading,
    bool? isSaving,
    bool? isSaved,
    String? type,
    int? categoryId,
    DateTime? date,
    String? amount,
    String? description,
    String? paymentMode,
    List<Category>? categories,
    int? editingId,
    String? error,
  }) {
    return TransactionFormState(
      isLoading: isLoading ?? this.isLoading,
      isSaving: isSaving ?? this.isSaving,
      isSaved: isSaved ?? this.isSaved,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      date: date ?? this.date,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      paymentMode: paymentMode ?? this.paymentMode,
      categories: categories ?? this.categories,
      editingId: editingId ?? this.editingId,
      error: error,
    );
  }

  @override
  List<Object?> get props => [
        isLoading, isSaving, isSaved, type, categoryId, date, amount,
        description, paymentMode, categories, editingId, error,
      ];
}

// ── BLoC ──

class TransactionFormBloc
    extends Bloc<TransactionEvent, TransactionFormState> {
  final AppDatabase db;

  TransactionFormBloc({required this.db})
      : super(TransactionFormState(date: DateTime.now())) {
    on<TransactionLoadCategories>(_onLoadCategories);
    on<TransactionTypeChanged>(_onTypeChanged);
    on<TransactionCategorySelected>(_onCategorySelected);
    on<TransactionDateChanged>(_onDateChanged);
    on<TransactionAmountChanged>(_onAmountChanged);
    on<TransactionDescriptionChanged>(_onDescriptionChanged);
    on<TransactionPaymentModeChanged>(_onPaymentModeChanged);
    on<TransactionSubmitted>(_onSubmitted);
    on<TransactionLoadForEdit>(_onLoadForEdit);
  }

  Future<void> _onLoadCategories(
      TransactionLoadCategories event, Emitter<TransactionFormState> emit) async {
    final cats = await db.getAllCategories();
    emit(state.copyWith(categories: cats));
  }

  void _onTypeChanged(
      TransactionTypeChanged event, Emitter<TransactionFormState> emit) {
    emit(state.copyWith(type: event.type, categoryId: null));
  }

  void _onCategorySelected(
      TransactionCategorySelected event, Emitter<TransactionFormState> emit) {
    emit(state.copyWith(categoryId: event.categoryId));
  }

  void _onDateChanged(
      TransactionDateChanged event, Emitter<TransactionFormState> emit) {
    emit(state.copyWith(date: event.date));
  }

  void _onAmountChanged(
      TransactionAmountChanged event, Emitter<TransactionFormState> emit) {
    emit(state.copyWith(amount: event.amount));
  }

  void _onDescriptionChanged(
      TransactionDescriptionChanged event, Emitter<TransactionFormState> emit) {
    emit(state.copyWith(description: event.description));
  }

  void _onPaymentModeChanged(
      TransactionPaymentModeChanged event, Emitter<TransactionFormState> emit) {
    emit(state.copyWith(paymentMode: event.paymentMode));
  }

  Future<void> _onLoadForEdit(
      TransactionLoadForEdit event, Emitter<TransactionFormState> emit) async {
    emit(state.copyWith(isLoading: true));
    final allTxns = await db.getAllTransactions();
    final txn = allTxns.firstWhere((t) => t.id == event.transactionId);
    final cats = await db.getAllCategories();

    emit(state.copyWith(
      isLoading: false,
      editingId: txn.id,
      type: txn.type,
      categoryId: txn.categoryId,
      date: txn.date,
      amount: txn.amount.toString(),
      description: txn.description ?? '',
      paymentMode: txn.paymentMode,
      categories: cats,
    ));
  }

  Future<void> _onSubmitted(
      TransactionSubmitted event, Emitter<TransactionFormState> emit) async {
    // Validate
    final amount = double.tryParse(state.amount);
    if (amount == null || amount <= 0) {
      emit(state.copyWith(error: 'Please enter a valid amount'));
      return;
    }
    if (state.categoryId == null) {
      emit(state.copyWith(error: 'Please select a category'));
      return;
    }

    emit(state.copyWith(isSaving: true, error: null));

    try {
      if (state.editingId != null) {
        // Update existing
        final existing = (await db.getAllTransactions())
            .firstWhere((t) => t.id == state.editingId);
        await db.updateTransaction(existing.copyWith(
          type: state.type,
          categoryId: state.categoryId!,
          amount: amount,
          description: drift.Value(state.description),
          paymentMode: state.paymentMode,
          date: state.date,
          updatedAt: drift.Value(DateTime.now()),
        ));
      } else {
        // Insert new
        await db.insertTransaction(TransactionsCompanion.insert(
          categoryId: state.categoryId!,
          type: state.type,
          amount: amount,
          description: drift.Value(
              state.description.isNotEmpty ? state.description : null),
          paymentMode: drift.Value(state.paymentMode),
          date: state.date,
        ));
      }
      emit(state.copyWith(isSaving: false, isSaved: true));
    } catch (e) {
      emit(state.copyWith(
          isSaving: false, error: 'Failed to save: ${e.toString()}'));
    }
  }
}

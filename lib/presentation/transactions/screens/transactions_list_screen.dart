import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/category_helper.dart';
import '../../../data/database/app_database.dart';

class TransactionsListScreen extends StatefulWidget {
  final AppDatabase db;
  const TransactionsListScreen({super.key, required this.db});

  @override
  State<TransactionsListScreen> createState() => _TransactionsListScreenState();
}

class _TransactionsListScreenState extends State<TransactionsListScreen> {
  String _filterType = 'all';
  List<Transaction> _transactions = [];
  List<Category> _categories = [];
  bool _isLoading = true;
  StreamSubscription<List<Transaction>>? _txnSubscription;

  @override
  void initState() {
    super.initState();
    _loadCategories();

    // Reactive stream: auto-updates when any transaction changes
    _txnSubscription = widget.db.watchAllTransactions().listen((transactions) {
      if (mounted) {
        setState(() {
          _transactions = transactions;
          _isLoading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _txnSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final categories = await widget.db.getAllCategories();
    if (mounted) {
      setState(() => _categories = categories);
    }
  }

  List<Transaction> get _filteredTransactions {
    if (_filterType == 'all') return _transactions;
    return _transactions.where((t) => t.type == _filterType).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filteredTransactions;

    // Group transactions by date
    final Map<String, List<Transaction>> grouped = {};
    for (final txn in filtered) {
      final key = DateFormatter.relative(txn.date);
      grouped.putIfAbsent(key, () => []).add(txn);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Transactions'),
        actions: [
          PopupMenuButton<String>(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.lightCardLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.filter_list_rounded,
                size: 20,
                color: _filterType != 'all'
                    ? AppColors.primaryIndigo
                    : null,
              ),
            ),
            onSelected: (val) => setState(() => _filterType = val),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'all',
                child: Row(
                  children: [
                    Icon(Icons.all_inclusive_rounded,
                        size: 18,
                        color: _filterType == 'all'
                            ? AppColors.primaryIndigo
                            : null),
                    const SizedBox(width: 8),
                    const Text('All'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'credit',
                child: Row(
                  children: [
                    Icon(Icons.arrow_downward_rounded,
                        size: 18,
                        color: _filterType == 'credit'
                            ? AppColors.accentEmerald
                            : null),
                    const SizedBox(width: 8),
                    const Text('Income Only'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'debit',
                child: Row(
                  children: [
                    Icon(Icons.arrow_upward_rounded,
                        size: 18,
                        color: _filterType == 'debit'
                            ? AppColors.accentCoral
                            : null),
                    const SizedBox(width: 8),
                    const Text('Expense Only'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primaryIndigo))
          : filtered.isEmpty
              ? _EmptyState(filterType: _filterType)
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  itemCount: grouped.length,
                  itemBuilder: (context, index) {
                    final dateKey = grouped.keys.elementAt(index);
                    final txns = grouped[dateKey]!;
                    final dayTotal = txns.fold<double>(0, (sum, t) {
                      return sum +
                          (t.type == 'credit' ? t.amount : -t.amount);
                    });

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 4),
                          child: Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                dateKey,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(
                                      color: AppColors.textGrey,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                              Text(
                                CurrencyFormatter.formatSigned(
                                    dayTotal.abs(), dayTotal >= 0),
                                style: TextStyle(
                                  color: dayTotal >= 0
                                      ? AppColors.accentEmerald
                                      : AppColors.accentCoral,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ...txns.map((txn) {
                          final cat = _categories
                              .where((c) => c.id == txn.categoryId)
                              .firstOrNull;
                          return _TransactionListItem(
                            transaction: txn,
                            category: cat,
                            isDark: isDark,
                            onTap: () {
                              context.push('/edit-transaction/${txn.id}');
                            },
                            onDelete: () async {
                              final confirm = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  title: const Text('Delete Transaction'),
                                  content: const Text(
                                      'Are you sure you want to delete this transaction?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, false),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () =>
                                          Navigator.pop(ctx, true),
                                      child: const Text('Delete',
                                          style: TextStyle(
                                              color:
                                                  AppColors.accentCoral)),
                                    ),
                                  ],
                                ),
                              );
                              if (confirm == true) {
                                await widget.db.deleteTransaction(txn.id);
                                // Stream auto-updates — no manual reload needed
                              }
                            },
                          );
                        }),
                      ],
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/new-transaction'),
        backgroundColor: AppColors.primaryIndigo,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
    );
  }
}

class _TransactionListItem extends StatelessWidget {
  final Transaction transaction;
  final Category? category;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _TransactionListItem({
    required this.transaction,
    this.category,
    required this.isDark,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isCredit = transaction.type == 'credit';
    final amountColor =
        isCredit ? AppColors.accentEmerald : AppColors.accentCoral;
    final catColor =
        category != null ? Color(category!.color) : AppColors.textGrey;

    return Dismissible(
      key: Key('txn_list_${transaction.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: AppColors.accentCoral.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_rounded,
            color: AppColors.accentCoral, size: 24),
      ),
      confirmDismiss: (_) async {
        onDelete();
        return false;
      },
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: catColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  CategoryHelper.getIcon(category?.name ?? 'Other'),
                  color: catColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category?.name ?? 'Unknown',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (transaction.description != null &&
                        transaction.description!.isNotEmpty)
                      Text(
                        transaction.description!,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    CurrencyFormatter.formatSigned(
                        transaction.amount, isCredit),
                    style: TextStyle(
                      color: amountColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    transaction.paymentMode,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String filterType;
  const _EmptyState({required this.filterType});

  @override
  Widget build(BuildContext context) {
    final label = switch (filterType) {
      'credit' => 'No income transactions yet',
      'debit' => 'No expense transactions yet',
      _ => 'No transactions yet',
    };
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.receipt_long_rounded,
              size: 64, color: AppColors.textDarkGrey),
          const SizedBox(height: 16),
          Text(label,
              style: TextStyle(color: AppColors.textDarkGrey, fontSize: 16)),
          const SizedBox(height: 8),
          Text('Tap + to add your first entry',
              style: TextStyle(color: AppColors.textDarkGrey, fontSize: 13)),
        ],
      ),
    );
  }
}

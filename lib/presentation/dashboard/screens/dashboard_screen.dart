import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/security_utils.dart';
import '../bloc/dashboard_bloc.dart';
import '../widgets/dashboard_widgets.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  String _userName = 'User';

  @override
  void initState() {
    super.initState();
    _loadUserName();
    // Note: DashboardLoad is fired in the router.
    // The BLoC's stream subscription auto-refreshes on any DB change.
  }

  Future<void> _loadUserName() async {
    final name = await SecurityUtils.getUserName();
    if (mounted) setState(() => _userName = name);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: BlocBuilder<DashboardBloc, DashboardState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryIndigo),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              context.read<DashboardBloc>().add(DashboardRefresh());
            },
            color: AppColors.primaryIndigo,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                // ── App Bar ──
                SliverAppBar(
                  floating: true,
                  backgroundColor:
                      isDark ? AppColors.darkBg : AppColors.lightBg,
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _greeting(),
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppColors.textGrey),
                      ),
                      Text(
                        _userName,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                  actions: [
                    IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkCard
                              : AppColors.lightCardLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.notifications_none_rounded,
                            size: 22),
                      ),
                      onPressed: () {},
                    ),
                    const SizedBox(width: 4),
                    IconButton(
                      icon: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkCard
                              : AppColors.lightCardLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.settings_rounded, size: 22),
                      ),
                      onPressed: () => context.push('/settings'),
                    ),
                    const SizedBox(width: 12),
                  ],
                ),

                // ── Body ──
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      const SizedBox(height: 8),

                      // ── Balance Card ──
                      BalanceCard(
                        income: state.totalIncome,
                        expense: state.totalExpense,
                        balance: state.balance,
                        periodLabel: DateFormatter.monthYear(state.periodStart),
                      ),
                      const SizedBox(height: 28),

                      // ── Quick Actions ──
                      _QuickActionsRow(
                        onNewEntry: () => context.push('/new-transaction'),
                        onExport: () => context.push('/reports'),
                        onViewAll: () => context.push('/transactions'),
                      ),
                      const SizedBox(height: 28),

                      // ── Category Breakdown ──
                      _SectionHeader(
                        title: 'Spending by Category',
                        icon: Icons.donut_large_rounded,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkCard
                              : AppColors.lightCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: CategoryDonutChart(
                          categoryTotals: state.categoryExpenseTotals,
                          categories: state.categories,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // ── Daily Spending ──
                      _SectionHeader(
                        title: 'Daily Spending',
                        icon: Icons.bar_chart_rounded,
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkCard
                              : AppColors.lightCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: SpendingBarChart(
                          dailyTotals: state.dailyTotals,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // ── Monthly Trends ──
                      _SectionHeader(
                        title: 'Income vs Expense',
                        icon: Icons.show_chart_rounded,
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _TrendLegendDot(
                                color: AppColors.accentEmerald,
                                label: 'Income'),
                            const SizedBox(width: 12),
                            _TrendLegendDot(
                                color: AppColors.accentCoral,
                                label: 'Expense'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkCard
                              : AppColors.lightCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder,
                          ),
                        ),
                        child: IncomeExpenseTrendChart(
                          monthlyTotals: state.monthlyTotals,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // ── Recent Transactions ──
                      _SectionHeader(
                        title: 'Recent Transactions',
                        icon: Icons.receipt_long_rounded,
                        trailing: TextButton(
                          onPressed: () => context.push('/transactions'),
                          child: const Text('View All',
                              style: TextStyle(
                                  color: AppColors.primaryIndigo,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (state.recentTransactions.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(40),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkCard
                                : AppColors.lightCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkBorder
                                  : AppColors.lightBorder,
                            ),
                          ),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(Icons.receipt_long_rounded,
                                    size: 48, color: AppColors.textDarkGrey),
                                const SizedBox(height: 12),
                                Text('No transactions yet',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                            color: AppColors.textDarkGrey)),
                                const SizedBox(height: 4),
                                Text('Tap + to add your first entry',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall),
                              ],
                            ),
                          ),
                        )
                      else
                        ...state.recentTransactions.map((txn) {
                          final cat = state.categories
                              .where((c) => c.id == txn.categoryId)
                              .firstOrNull;
                          return TransactionTile(
                            transaction: txn,
                            category: cat,
                            onTap: () {
                              context.push('/edit-transaction/${txn.id}');
                            },
                            onDismissed: () {
                              context
                                  .read<DashboardBloc>()
                                  .db
                                  .deleteTransaction(txn.id);
                              // Stream auto-refreshes — no manual event needed
                            },
                          );
                        }),
                      const SizedBox(height: 100), // Bottom padding for FAB
                    ]),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/new-transaction'),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New Entry',
            style: TextStyle(fontWeight: FontWeight.w600)),
        backgroundColor: AppColors.primaryIndigo,
        foregroundColor: Colors.white,
        elevation: 8,
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

class _QuickActionsRow extends StatelessWidget {
  final VoidCallback onNewEntry;
  final VoidCallback onExport;
  final VoidCallback onViewAll;

  const _QuickActionsRow({
    required this.onNewEntry,
    required this.onExport,
    required this.onViewAll,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _QuickActionButton(
          icon: Icons.add_circle_rounded,
          label: 'New Entry',
          color: AppColors.primaryIndigo,
          onTap: onNewEntry,
        ),
        const SizedBox(width: 12),
        _QuickActionButton(
          icon: Icons.picture_as_pdf_rounded,
          label: 'Export',
          color: AppColors.accentCoral,
          onTap: onExport,
        ),
        const SizedBox(width: 12),
        _QuickActionButton(
          icon: Icons.list_alt_rounded,
          label: 'All',
          color: AppColors.accentEmerald,
          onTap: onViewAll,
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget? trailing;

  const _SectionHeader({
    required this.title,
    required this.icon,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: AppColors.primaryIndigo),
        const SizedBox(width: 8),
        Expanded(
          child: Text(title,
              style: Theme.of(context).textTheme.titleLarge),
        ),
        ?trailing,
      ],
    );
  }
}

class _TrendLegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _TrendLegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(fontSize: 10)),
      ],
    );
  }
}

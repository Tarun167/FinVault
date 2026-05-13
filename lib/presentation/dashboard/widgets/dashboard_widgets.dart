import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/database/app_database.dart';

class BalanceCard extends StatelessWidget {
  final double income;
  final double expense;
  final double balance;
  final String periodLabel;

  const BalanceCard({
    super.key,
    required this.income,
    required this.expense,
    required this.balance,
    required this.periodLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: AppColors.balanceCardGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryIndigo.withValues(alpha: 0.4),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                periodLabel,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.account_balance_wallet_rounded,
                        size: 14, color: Colors.white70),
                    SizedBox(width: 4),
                    Text('Balance',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            CurrencyFormatter.format(balance),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w700,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _MetricRow(
                  icon: Icons.arrow_downward_rounded,
                  iconColor: AppColors.accentEmerald,
                  label: 'Income',
                  value: CurrencyFormatter.compact(income),
                ),
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.white24,
              ),
              Expanded(
                child: _MetricRow(
                  icon: Icons.arrow_upward_rounded,
                  iconColor: AppColors.accentCoral,
                  label: 'Expense',
                  value: CurrencyFormatter.compact(expense),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  const _MetricRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style:
                    const TextStyle(color: Colors.white54, fontSize: 11)),
            Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ],
    );
  }
}

class CategoryDonutChart extends StatelessWidget {
  final Map<int, double> categoryTotals;
  final List<Category> categories;

  const CategoryDonutChart({
    super.key,
    required this.categoryTotals,
    required this.categories,
  });

  @override
  Widget build(BuildContext context) {
    if (categoryTotals.isEmpty) {
      return _EmptyChartPlaceholder(
        icon: Icons.donut_large_rounded,
        label: 'No expense data yet',
      );
    }

    final sections = <PieChartSectionData>[];
    final legendItems = <_LegendItem>[];
    final total = categoryTotals.values.fold(0.0, (a, b) => a + b);

    final sortedEntries = categoryTotals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    for (var i = 0; i < sortedEntries.length && i < 6; i++) {
      final entry = sortedEntries[i];
      final cat = categories.firstWhere(
        (c) => c.id == entry.key,
        orElse: () => categories.first,
      );
      final pct = (entry.value / total * 100);
      final color = Color(cat.color);

      sections.add(PieChartSectionData(
        value: entry.value,
        color: color,
        radius: 24,
        title: '',
      ));
      legendItems.add(_LegendItem(
        color: color,
        name: cat.name,
        amount: CurrencyFormatter.compact(entry.value),
        percentage: '${pct.toStringAsFixed(1)}%',
      ));
    }

    return Column(
      children: [
        SizedBox(
          height: 160,
          child: PieChart(
            PieChartData(
              sections: sections,
              centerSpaceRadius: 50,
              sectionsSpace: 3,
            ),
          ),
        ),
        const SizedBox(height: 16),
        ...legendItems.map((item) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: item.color,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(item.name,
                        style: Theme.of(context).textTheme.bodySmall),
                  ),
                  Text(item.percentage,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(width: 12),
                  Text(item.amount,
                      style: Theme.of(context)
                          .textTheme
                          .bodySmall
                          ?.copyWith(fontWeight: FontWeight.w600)),
                ],
              ),
            )),
      ],
    );
  }
}

class _LegendItem {
  final Color color;
  final String name;
  final String amount;
  final String percentage;

  _LegendItem({
    required this.color,
    required this.name,
    required this.amount,
    required this.percentage,
  });
}

class SpendingBarChart extends StatelessWidget {
  final List<Map<String, dynamic>> dailyTotals;

  const SpendingBarChart({super.key, required this.dailyTotals});

  @override
  Widget build(BuildContext context) {
    if (dailyTotals.isEmpty) {
      return _EmptyChartPlaceholder(
        icon: Icons.bar_chart_rounded,
        label: 'No spending data yet',
      );
    }

    // Take last 7 days
    final data = dailyTotals.length > 7
        ? dailyTotals.sublist(dailyTotals.length - 7)
        : dailyTotals;

    final maxY = data
        .map((d) => (d['debit'] as double))
        .fold(0.0, (a, b) => a > b ? a : b);

    return SizedBox(
      height: 180,
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: maxY * 1.2,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  CurrencyFormatter.compact(rod.toY),
                  const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 12),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, _) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= data.length) {
                    return const SizedBox.shrink();
                  }
                  final date = data[idx]['date'] as String;
                  final parts = date.split('-');
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${parts[2]}/${parts[1]}',
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textGrey),
                    ),
                  );
                },
              ),
            ),
            leftTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          gridData: const FlGridData(show: false),
          barGroups: List.generate(data.length, (i) {
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: data[i]['debit'] as double,
                  color: AppColors.primaryIndigo,
                  width: 16,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(6)),
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryIndigo, AppColors.primaryIndigoLight],
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class IncomeExpenseTrendChart extends StatelessWidget {
  final List<Map<String, dynamic>> monthlyTotals;

  const IncomeExpenseTrendChart({super.key, required this.monthlyTotals});

  @override
  Widget build(BuildContext context) {
    if (monthlyTotals.isEmpty) {
      return _EmptyChartPlaceholder(
        icon: Icons.show_chart_rounded,
        label: 'No trend data yet',
      );
    }

    final maxY = monthlyTotals
        .expand((d) => [d['credit'] as double, d['debit'] as double])
        .fold(0.0, (a, b) => a > b ? a : b);

    return SizedBox(
      height: 180,
      child: LineChart(
        LineChartData(
          maxY: maxY * 1.2,
          minY: 0,
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, _) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= monthlyTotals.length) {
                    return const SizedBox.shrink();
                  }
                  final date = monthlyTotals[idx]['date'] as String;
                  final parts = date.split('-');
                  const months = [
                    '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
                    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
                  ];
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      months[int.parse(parts[1])],
                      style: const TextStyle(
                          fontSize: 10, color: AppColors.textGrey),
                    ),
                  );
                },
              ),
            ),
            leftTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY > 0 ? maxY / 4 : 1,
            getDrawingHorizontalLine: (_) => FlLine(
              color: AppColors.darkBorder,
              strokeWidth: 0.5,
            ),
          ),
          lineBarsData: [
            // Income line
            LineChartBarData(
              spots: List.generate(monthlyTotals.length, (i) {
                return FlSpot(i.toDouble(), monthlyTotals[i]['credit'] as double);
              }),
              isCurved: true,
              color: AppColors.accentEmerald,
              barWidth: 3,
              dotData: FlDotData(
                show: true,
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: 4,
                  color: AppColors.accentEmerald,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.accentEmerald.withValues(alpha: 0.1),
              ),
            ),
            // Expense line
            LineChartBarData(
              spots: List.generate(monthlyTotals.length, (i) {
                return FlSpot(i.toDouble(), monthlyTotals[i]['debit'] as double);
              }),
              isCurved: true,
              color: AppColors.accentCoral,
              barWidth: 3,
              dotData: FlDotData(
                show: true,
                getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                  radius: 4,
                  color: AppColors.accentCoral,
                  strokeWidth: 2,
                  strokeColor: Colors.white,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.accentCoral.withValues(alpha: 0.1),
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipItems: (spots) {
                return spots.map((spot) {
                  final isIncome = spot.barIndex == 0;
                  return LineTooltipItem(
                    CurrencyFormatter.compact(spot.y),
                    TextStyle(
                      color: isIncome
                          ? AppColors.accentEmerald
                          : AppColors.accentCoral,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  );
                }).toList();
              },
            ),
          ),
        ),
      ),
    );
  }
}

class TransactionTile extends StatelessWidget {
  final Transaction transaction;
  final Category? category;
  final VoidCallback? onTap;
  final VoidCallback? onDismissed;

  const TransactionTile({
    super.key,
    required this.transaction,
    this.category,
    this.onTap,
    this.onDismissed,
  });

  @override
  Widget build(BuildContext context) {
    final isCredit = transaction.type == 'credit';
    final amountColor = isCredit ? AppColors.accentEmerald : AppColors.accentCoral;
    final catColor =
        category != null ? Color(category!.color) : AppColors.textGrey;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget tile = Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Category icon
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: catColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              isCredit
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: catColor,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          // Details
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
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      transaction.description!,
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
            ),
          ),
          // Amount & Date
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyFormatter.formatSigned(
                    transaction.amount, isCredit),
                style: TextStyle(
                  color: amountColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                DateFormatter.relative(transaction.date),
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );

    if (onDismissed != null) {
      tile = Dismissible(
        key: Key('txn_${transaction.id}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          decoration: BoxDecoration(
            color: AppColors.accentCoral.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Icon(Icons.delete_rounded,
              color: AppColors.accentCoral, size: 28),
        ),
        onDismissed: (_) => onDismissed!(),
        child: tile,
      );
    }

    return GestureDetector(onTap: onTap, child: tile);
  }
}

class _EmptyChartPlaceholder extends StatelessWidget {
  final IconData icon;
  final String label;

  const _EmptyChartPlaceholder({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 160,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.textDarkGrey),
            const SizedBox(height: 8),
            Text(label,
                style: TextStyle(
                    color: AppColors.textDarkGrey, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/category_helper.dart';
import '../../../core/utils/formatters.dart';
import '../bloc/transaction_form_bloc.dart';

class NewTransactionScreen extends StatefulWidget {
  final int? editId;
  const NewTransactionScreen({super.key, this.editId});

  @override
  State<NewTransactionScreen> createState() => _NewTransactionScreenState();
}

class _NewTransactionScreenState extends State<NewTransactionScreen> {
  final _amountController = TextEditingController();
  final _descController = TextEditingController();
  bool _showCalendar = false;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<TransactionFormBloc>();
    bloc.add(TransactionLoadCategories());
    if (widget.editId != null) {
      bloc.add(TransactionLoadForEdit(widget.editId!));
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return BlocConsumer<TransactionFormBloc, TransactionFormState>(
      listener: (context, state) {
        if (state.isSaved) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(widget.editId != null
                  ? 'Transaction updated!'
                  : 'Transaction added!'),
              backgroundColor: AppColors.accentEmerald,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          );
          context.pop();
        }
        if (state.editingId != null && _amountController.text.isEmpty) {
          _amountController.text = state.amount;
          _descController.text = state.description;
        }
      },
      builder: (context, state) {
        if (state.isLoading) {
          return const Scaffold(
            body: Center(
                child:
                    CircularProgressIndicator(color: AppColors.primaryIndigo)),
          );
        }

        final filteredCategories = state.categories
            .where((c) =>
                c.type == (state.type == 'credit' ? 'income' : 'expense'))
            .toList();

        return Scaffold(
          appBar: AppBar(
            title: Text(widget.editId != null ? 'Edit Transaction' : 'New Entry'),
            leading: IconButton(
              icon: const Icon(Icons.close_rounded),
              onPressed: () => context.pop(),
            ),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Type Toggle ──
                _TypeToggle(
                  currentType: state.type,
                  onChanged: (type) {
                    context
                        .read<TransactionFormBloc>()
                        .add(TransactionTypeChanged(type));
                  },
                ),
                const SizedBox(height: 28),

                // ── Amount Input ──
                Text('Amount',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: state.type == 'credit'
                        ? AppColors.accentEmerald
                        : AppColors.accentCoral,
                  ),
                  decoration: InputDecoration(
                    prefixText: '₹ ',
                    prefixStyle: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: state.type == 'credit'
                          ? AppColors.accentEmerald
                          : AppColors.accentCoral,
                    ),
                    hintText: '0.00',
                    hintStyle: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textDarkGrey.withValues(alpha: 0.5),
                    ),
                  ),
                  onChanged: (val) {
                    context
                        .read<TransactionFormBloc>()
                        .add(TransactionAmountChanged(val));
                  },
                ),
                const SizedBox(height: 28),

                // ── Date Picker ──
                Text('Date', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => setState(() => _showCalendar = !_showCalendar),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkCardLight
                          : AppColors.lightCardLight,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today_rounded,
                            size: 20, color: AppColors.primaryIndigo),
                        const SizedBox(width: 12),
                        Text(
                          DateFormatter.full(state.date),
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                        const Spacer(),
                        Icon(
                          _showCalendar
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: AppColors.textGrey,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_showCalendar) ...[
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkCard
                          : AppColors.lightCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? AppColors.darkBorder
                            : AppColors.lightBorder,
                      ),
                    ),
                    child: TableCalendar(
                      firstDay: DateTime(2020),
                      lastDay: DateTime.now(),
                      focusedDay: state.date,
                      selectedDayPredicate: (day) =>
                          isSameDay(day, state.date),
                      onDaySelected: (selected, focused) {
                        context
                            .read<TransactionFormBloc>()
                            .add(TransactionDateChanged(selected));
                        setState(() => _showCalendar = false);
                      },
                      calendarStyle: CalendarStyle(
                        selectedDecoration: const BoxDecoration(
                          color: AppColors.primaryIndigo,
                          shape: BoxShape.circle,
                        ),
                        todayDecoration: BoxDecoration(
                          color: AppColors.primaryIndigo.withValues(alpha: 0.3),
                          shape: BoxShape.circle,
                        ),
                        weekendTextStyle:
                            const TextStyle(color: AppColors.accentCoral),
                        defaultTextStyle: TextStyle(
                          color: isDark
                              ? AppColors.textWhite
                              : AppColors.textDark,
                        ),
                      ),
                      headerStyle: HeaderStyle(
                        formatButtonVisible: false,
                        titleCentered: true,
                        titleTextStyle: TextStyle(
                          color: isDark
                              ? AppColors.textWhite
                              : AppColors.textDark,
                          fontWeight: FontWeight.w600,
                        ),
                        leftChevronIcon: Icon(
                          Icons.chevron_left_rounded,
                          color: isDark
                              ? AppColors.textWhite
                              : AppColors.textDark,
                        ),
                        rightChevronIcon: Icon(
                          Icons.chevron_right_rounded,
                          color: isDark
                              ? AppColors.textWhite
                              : AppColors.textDark,
                        ),
                      ),
                      daysOfWeekStyle: const DaysOfWeekStyle(
                        weekdayStyle: TextStyle(
                            color: AppColors.textGrey, fontSize: 12),
                        weekendStyle: TextStyle(
                            color: AppColors.accentCoral, fontSize: 12),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 28),

                // ── Category Selector ──
                Text('Category',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: filteredCategories.map((cat) {
                    final isSelected = state.categoryId == cat.id;
                    final catColor = Color(cat.color);
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        context
                            .read<TransactionFormBloc>()
                            .add(TransactionCategorySelected(cat.id));
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? catColor.withValues(alpha: 0.2)
                              : isDark
                                  ? AppColors.darkCardLight
                                  : AppColors.lightCardLight,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? catColor
                                : isDark
                                    ? AppColors.darkBorder
                                    : AppColors.lightBorder,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CategoryHelper.getIcon(cat.name),
                              size: 18,
                              color: isSelected ? catColor : AppColors.textGrey,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              cat.name,
                              style: TextStyle(
                                color: isSelected
                                    ? catColor
                                    : isDark
                                        ? AppColors.textWhite
                                        : AppColors.textDark,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 28),

                // ── Description ──
                Text('Description (optional)',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                TextField(
                  controller: _descController,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Lunch with friends, Monthly rent...',
                    prefixIcon: Icon(Icons.notes_rounded,
                        color: AppColors.primaryIndigo),
                  ),
                  onChanged: (val) {
                    context
                        .read<TransactionFormBloc>()
                        .add(TransactionDescriptionChanged(val));
                  },
                ),
                const SizedBox(height: 28),

                // ── Payment Mode ──
                Text('Payment Mode',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: AppConstants.paymentModes.map((mode) {
                    final isSelected = state.paymentMode == mode;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        context
                            .read<TransactionFormBloc>()
                            .add(TransactionPaymentModeChanged(mode));
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryIndigo.withValues(alpha: 0.15)
                              : isDark
                                  ? AppColors.darkCardLight
                                  : AppColors.lightCardLight,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.primaryIndigo
                                : isDark
                                    ? AppColors.darkBorder
                                    : AppColors.lightBorder,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              CategoryHelper.getPaymentModeIcon(mode),
                              size: 16,
                              color: isSelected
                                  ? AppColors.primaryIndigo
                                  : AppColors.textGrey,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              mode,
                              style: TextStyle(
                                color: isSelected
                                    ? AppColors.primaryIndigo
                                    : isDark
                                        ? AppColors.textWhite
                                        : AppColors.textDark,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // ── Error ──
                if (state.error != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.accentCoral.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.error_outline_rounded,
                            color: AppColors.accentCoral, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(state.error!,
                              style: const TextStyle(
                                  color: AppColors.accentCoral, fontSize: 13)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                // ── Submit Button ──
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: state.isSaving
                        ? null
                        : () {
                            context
                                .read<TransactionFormBloc>()
                                .add(TransactionSubmitted());
                          },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: state.type == 'credit'
                          ? AppColors.accentEmerald
                          : AppColors.primaryIndigo,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 4,
                    ),
                    child: state.isSaving
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : Text(
                            widget.editId != null
                                ? 'Update Transaction'
                                : state.type == 'credit'
                                    ? 'Add Income'
                                    : 'Add Expense',
                            style: const TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TypeToggle extends StatelessWidget {
  final String currentType;
  final ValueChanged<String> onChanged;

  const _TypeToggle({required this.currentType, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCardLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _TypeOption(
            label: 'Expense',
            icon: Icons.arrow_upward_rounded,
            isSelected: currentType == 'debit',
            color: AppColors.accentCoral,
            onTap: () => onChanged('debit'),
          ),
          _TypeOption(
            label: 'Income',
            icon: Icons.arrow_downward_rounded,
            isSelected: currentType == 'credit',
            color: AppColors.accentEmerald,
            onTap: () => onChanged('credit'),
          ),
        ],
      ),
    );
  }
}

class _TypeOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _TypeOption({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: isSelected ? color.withValues(alpha: 0.15) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? color : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: isSelected ? color : AppColors.textGrey),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? color : AppColors.textGrey,
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

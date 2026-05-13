import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/database/app_database.dart';

class ReportsScreen extends StatefulWidget {
  final AppDatabase db;
  const ReportsScreen({super.key, required this.db});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String _period = 'month';
  DateTime _startDate = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _endDate = DateTime.now();
  bool _isGenerating = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Export Report'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Period Selection ──
            Text('Report Period',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _PeriodChip(
                  label: 'This Month',
                  isSelected: _period == 'month',
                  onTap: () {
                    setState(() {
                      _period = 'month';
                      final now = DateTime.now();
                      _startDate = DateTime(now.year, now.month, 1);
                      _endDate = now;
                    });
                  },
                ),
                _PeriodChip(
                  label: 'Last Quarter',
                  isSelected: _period == 'quarter',
                  onTap: () {
                    setState(() {
                      _period = 'quarter';
                      final now = DateTime.now();
                      _startDate = DateTime(now.year, now.month - 3, 1);
                      _endDate = now;
                    });
                  },
                ),
                _PeriodChip(
                  label: 'This Year',
                  isSelected: _period == 'year',
                  onTap: () {
                    setState(() {
                      _period = 'year';
                      _startDate = DateTime(DateTime.now().year, 1, 1);
                      _endDate = DateTime.now();
                    });
                  },
                ),
                _PeriodChip(
                  label: 'All Time',
                  isSelected: _period == 'all',
                  onTap: () {
                    setState(() {
                      _period = 'all';
                      _startDate = DateTime(2020, 1, 1);
                      _endDate = DateTime.now();
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),

            // ── Date Range Display ──
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkCard : AppColors.lightCard,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.date_range_rounded,
                      color: AppColors.primaryIndigo),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${DateFormatter.full(_startDate)}  →  ${DateFormatter.full(_endDate)}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // ── Report Info ──
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primaryIndigo.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: AppColors.primaryIndigo.withValues(alpha: 0.3),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          color: AppColors.primaryIndigo, size: 20),
                      const SizedBox(width: 8),
                      Text('Report includes:',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(color: AppColors.primaryIndigo)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const _InfoRow('Executive financial summary'),
                  const _InfoRow('Category-wise breakdown table'),
                  const _InfoRow('Complete transaction ledger'),
                  const _InfoRow('Income vs Expense analysis'),
                ],
              ),
            ),

            const Spacer(),

            // ── Generate Button ──
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton.icon(
                onPressed: _isGenerating ? null : _generatePdf,
                icon: _isGenerating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.picture_as_pdf_rounded),
                label: Text(
                  _isGenerating ? 'Generating...' : 'Generate PDF Report',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryIndigo,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 4,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _generatePdf() async {
    setState(() => _isGenerating = true);

    try {
      // Load fonts from bundled assets (works offline, supports ₹)
      final regularFontData = await rootBundle.load('assets/fonts/NotoSans-Regular.ttf');
      final boldFontData = await rootBundle.load('assets/fonts/NotoSans-Bold.ttf');
      final regularFont = pw.Font.ttf(regularFontData);
      final boldFont = pw.Font.ttf(boldFontData);

      final transactions =
          await widget.db.getTransactionsByDateRange(_startDate, _endDate);
      final categories = await widget.db.getAllCategories();
      final totalIncome =
          await widget.db.getTotalByType('credit', _startDate, _endDate);
      final totalExpense =
          await widget.db.getTotalByType('debit', _startDate, _endDate);
      final catExpTotals =
          await widget.db.getCategoryTotals('debit', _startDate, _endDate);
      final catIncTotals =
          await widget.db.getCategoryTotals('credit', _startDate, _endDate);

      final pdf = pw.Document();
      final dateFormat = DateFormat('dd MMM yyyy');
      final currFormat =
          NumberFormat.currency(locale: 'en_IN', symbol: '\u20B9', decimalDigits: 2);

      // Define text styles using NotoSans (supports ₹)
      final baseStyle = pw.TextStyle(font: regularFont, fontSize: 10);
      final boldStyle = pw.TextStyle(font: boldFont, fontSize: 10);
      final headerBold = pw.TextStyle(font: boldFont, fontSize: 16);
      final titleBold = pw.TextStyle(font: boldFont, fontSize: 24);
      final smallGrey = pw.TextStyle(font: regularFont, fontSize: 11, color: PdfColors.grey700);
      final tinyGrey = pw.TextStyle(font: regularFont, fontSize: 9, color: PdfColors.grey500);
      final tinyLabel = pw.TextStyle(font: regularFont, fontSize: 9, color: PdfColors.grey600);

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          theme: pw.ThemeData.withFont(
            base: regularFont,
            bold: boldFont,
          ),
          header: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('FinVault', style: titleBold),
                  pw.Text('Financial Report',
                      style: pw.TextStyle(font: regularFont, fontSize: 14, color: PdfColors.grey600)),
                ],
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                '${dateFormat.format(_startDate)} \u2014 ${dateFormat.format(_endDate)}',
                style: smallGrey,
              ),
              pw.Divider(thickness: 1, color: PdfColors.grey300),
              pw.SizedBox(height: 8),
            ],
          ),
          footer: (context) => pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Generated by FinVault', style: tinyGrey),
              pw.Text('Page ${context.pageNumber} of ${context.pagesCount}',
                  style: tinyGrey),
            ],
          ),
          build: (context) => [
            // ── Executive Summary ──
            pw.Text('Executive Summary', style: headerBold),
            pw.SizedBox(height: 12),
            pw.Row(
              children: [
                _pdfSummaryBox('Total Income', currFormat.format(totalIncome),
                    PdfColors.green700, boldStyle, tinyLabel),
                pw.SizedBox(width: 16),
                _pdfSummaryBox('Total Expense', currFormat.format(totalExpense),
                    PdfColors.red700, boldStyle, tinyLabel),
                pw.SizedBox(width: 16),
                _pdfSummaryBox(
                    'Net Balance',
                    currFormat.format(totalIncome - totalExpense),
                    totalIncome >= totalExpense
                        ? PdfColors.green700
                        : PdfColors.red700,
                    boldStyle,
                    tinyLabel),
              ],
            ),
            pw.SizedBox(height: 8),
            pw.Row(
              children: [
                _pdfSummaryBox(
                    'Total Transactions',
                    transactions.length.toString(),
                    PdfColors.blue700,
                    boldStyle,
                    tinyLabel),
                pw.SizedBox(width: 16),
                _pdfSummaryBox(
                    'Avg Daily Spend',
                    currFormat.format(totalExpense /
                        (_endDate.difference(_startDate).inDays + 1)
                            .clamp(1, 9999)),
                    PdfColors.orange700,
                    boldStyle,
                    tinyLabel),
                pw.SizedBox(width: 16),
                pw.Expanded(child: pw.SizedBox()),
              ],
            ),
            pw.SizedBox(height: 24),

            // ── Category Breakdown ──
            pw.Text('Expense by Category', style: headerBold),
            pw.SizedBox(height: 8),
            if (catExpTotals.isNotEmpty)
              pw.TableHelper.fromTextArray(
                headerStyle: boldStyle,
                cellStyle: baseStyle,
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.grey200),
                cellPadding: const pw.EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                headers: ['Category', 'Amount', '% of Total', 'Txns'],
                data: catExpTotals.entries.map((e) {
                  final cat = categories
                      .where((c) => c.id == e.key)
                      .firstOrNull;
                  final pct = totalExpense > 0
                      ? (e.value / totalExpense * 100).toStringAsFixed(1)
                      : '0';
                  final txnCount = transactions
                      .where((t) =>
                          t.categoryId == e.key && t.type == 'debit')
                      .length;
                  return [
                    cat?.name ?? 'Unknown',
                    currFormat.format(e.value),
                    '$pct%',
                    txnCount.toString(),
                  ];
                }).toList(),
              ),
            pw.SizedBox(height: 24),

            // ── Income Breakdown ──
            if (catIncTotals.isNotEmpty) ...[
              pw.Text('Income by Category', style: headerBold),
              pw.SizedBox(height: 8),
              pw.TableHelper.fromTextArray(
                headerStyle: boldStyle,
                cellStyle: baseStyle,
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.grey200),
                cellPadding: const pw.EdgeInsets.symmetric(
                    horizontal: 8, vertical: 4),
                headers: ['Category', 'Amount', '% of Total'],
                data: catIncTotals.entries.map((e) {
                  final cat = categories
                      .where((c) => c.id == e.key)
                      .firstOrNull;
                  final pct = totalIncome > 0
                      ? (e.value / totalIncome * 100).toStringAsFixed(1)
                      : '0';
                  return [
                    cat?.name ?? 'Unknown',
                    currFormat.format(e.value),
                    '$pct%',
                  ];
                }).toList(),
              ),
              pw.SizedBox(height: 24),
            ],

            // ── Transaction Ledger ──
            pw.Text('Transaction Ledger', style: headerBold),
            pw.SizedBox(height: 8),
            if (transactions.isNotEmpty)
              pw.TableHelper.fromTextArray(
                headerStyle: pw.TextStyle(font: boldFont, fontSize: 9),
                cellStyle: pw.TextStyle(font: regularFont, fontSize: 9),
                headerDecoration:
                    const pw.BoxDecoration(color: PdfColors.grey200),
                cellPadding: const pw.EdgeInsets.symmetric(
                    horizontal: 6, vertical: 3),
                headers: ['Date', 'Category', 'Description', 'Type', 'Amount'],
                data: transactions.map((txn) {
                  final cat = categories
                      .where((c) => c.id == txn.categoryId)
                      .firstOrNull;
                  return [
                    dateFormat.format(txn.date),
                    cat?.name ?? 'Unknown',
                    txn.description ?? '-',
                    txn.type == 'credit' ? 'Income' : 'Expense',
                    currFormat.format(txn.amount),
                  ];
                }).toList(),
              )
            else
              pw.Text('No transactions for this period.',
                  style: pw.TextStyle(
                      font: regularFont, fontSize: 11, color: PdfColors.grey600)),
          ],
        ),
      );

      // Show preview
      if (mounted) {
        await Printing.layoutPdf(
          onLayout: (format) => pdf.save(),
          name:
              'FinVault_Report_${DateFormat('yyyyMMdd').format(_startDate)}_${DateFormat('yyyyMMdd').format(_endDate)}',
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error generating PDF: $e'),
            backgroundColor: AppColors.accentCoral,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  pw.Widget _pdfSummaryBox(
      String label, String value, PdfColor color, pw.TextStyle boldStyle, pw.TextStyle labelStyle) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey300),
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: labelStyle),
            pw.SizedBox(height: 4),
            pw.Text(value,
                style: boldStyle.copyWith(
                    fontSize: 13, color: color)),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String text;
  const _InfoRow(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, left: 28),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: const BoxDecoration(
              color: AppColors.primaryIndigo,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(text, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PeriodChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryIndigo.withValues(alpha: 0.15)
              : isDark
                  ? AppColors.darkCard
                  : AppColors.lightCardLight,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? AppColors.primaryIndigo
                : isDark
                    ? AppColors.darkBorder
                    : AppColors.lightBorder,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? AppColors.primaryIndigo : AppColors.textGrey,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
    );
  }
}

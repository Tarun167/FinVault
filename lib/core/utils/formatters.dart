import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _inr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _compact = NumberFormat.compactCurrency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 1,
  );

  static String format(double amount) => _inr.format(amount);

  static String compact(double amount) => _compact.format(amount);

  static String formatSigned(double amount, bool isCredit) {
    final prefix = isCredit ? '+ ' : '- ';
    return '$prefix${_inr.format(amount.abs())}';
  }
}

class DateFormatter {
  DateFormatter._();

  static final DateFormat _full = DateFormat('dd MMM yyyy');
  static final DateFormat _short = DateFormat('dd MMM');
  static final DateFormat _monthYear = DateFormat('MMMM yyyy');
  static final DateFormat _dayMonth = DateFormat('dd/MM');
  static final DateFormat _time = DateFormat('hh:mm a');
  static final DateFormat _weekday = DateFormat('EEEE');

  static String full(DateTime date) => _full.format(date);
  static String short(DateTime date) => _short.format(date);
  static String monthYear(DateTime date) => _monthYear.format(date);
  static String dayMonth(DateTime date) => _dayMonth.format(date);
  static String time(DateTime date) => _time.format(date);
  static String weekday(DateTime date) => _weekday.format(date);

  static String relative(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays == 0) return 'Today';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return _weekday.format(date);
    return _full.format(date);
  }
}

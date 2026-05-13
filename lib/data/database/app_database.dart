import 'dart:io';
import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/constants/app_constants.dart';

part 'app_database.g.dart';

// ── Tables ──

class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 100)();
  TextColumn get iconName => text().withDefault(const Constant('category'))();
  IntColumn get color => integer()();
  TextColumn get type => text()(); // 'income', 'expense', 'both'
  BoolColumn get isDefault => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}

class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId =>
      integer().references(Categories, #id)();
  TextColumn get type => text()(); // 'credit' or 'debit'
  RealColumn get amount => real()();
  TextColumn get description => text().nullable()();
  TextColumn get paymentMode =>
      text().withDefault(const Constant('Cash'))();
  DateTimeColumn get date => dateTime()();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().nullable()();
}

class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId =>
      integer().references(Categories, #id)();
  RealColumn get amount => real()();
  IntColumn get monthYear => integer()(); // YYYYMM format
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}

// ── Database ──

@DriftDatabase(tables: [Categories, Transactions, Budgets])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  @override
  int get schemaVersion => AppConstants.dbVersion;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
        await _seedDefaultCategories();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // Future migrations go here
      },
    );
  }

  // ── Seed Default Categories ──

  Future<void> _seedDefaultCategories() async {
    final expenseCategories = AppConstants.defaultExpenseCategories;
    final incomeCategories = AppConstants.defaultIncomeCategories;
    final colors = [
      0xFFFF6B6B, 0xFF26C6DA, 0xFFFFB74D, 0xFF7C4DFF, 0xFF00D09C,
      0xFFFF7043, 0xFF42A5F5, 0xFFAB47BC, 0xFF66BB6A, 0xFF8E92BC,
    ];
    final incomeColors = [
      0xFF00D09C, 0xFF26C6DA, 0xFFFFB74D, 0xFFFF7043, 0xFF42A5F5, 0xFF8E92BC,
    ];

    for (var i = 0; i < expenseCategories.length; i++) {
      await into(categories).insert(CategoriesCompanion.insert(
        name: expenseCategories[i],
        iconName: Value(expenseCategories[i].toLowerCase()),
        color: colors[i % colors.length],
        type: 'expense',
      ));
    }
    for (var i = 0; i < incomeCategories.length; i++) {
      await into(categories).insert(CategoriesCompanion.insert(
        name: incomeCategories[i],
        iconName: Value(incomeCategories[i].toLowerCase()),
        color: incomeColors[i % incomeColors.length],
        type: 'income',
      ));
    }
  }

  // ── Category Queries ──

  Future<List<Category>> getAllCategories() => select(categories).get();

  Future<List<Category>> getCategoriesByType(String type) {
    return (select(categories)..where((c) => c.type.equals(type))).get();
  }

  Future<int> insertCategory(CategoriesCompanion category) {
    return into(categories).insert(category);
  }

  Future<bool> updateCategory(Category category) {
    return update(categories).replace(category);
  }

  Future<int> deleteCategory(int id) {
    return (delete(categories)..where((c) => c.id.equals(id))).go();
  }

  // ── Transaction Queries ──

  Future<List<Transaction>> getAllTransactions() {
    return (select(transactions)
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc)
          ]))
        .get();
  }

  Stream<List<Transaction>> watchAllTransactions() {
    return (select(transactions)
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc)
          ]))
        .watch();
  }

  Future<List<Transaction>> getTransactionsByDateRange(
      DateTime start, DateTime end) {
    return (select(transactions)
          ..where((t) => t.date.isBetweenValues(start, end))
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc)
          ]))
        .get();
  }

  Stream<List<Transaction>> watchTransactionsByDateRange(
      DateTime start, DateTime end) {
    return (select(transactions)
          ..where((t) => t.date.isBetweenValues(start, end))
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc)
          ]))
        .watch();
  }

  Future<List<Transaction>> getRecentTransactions({int limit = 10}) {
    return (select(transactions)
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc)
          ])
          ..limit(limit))
        .get();
  }

  Stream<List<Transaction>> watchRecentTransactions({int limit = 10}) {
    return (select(transactions)
          ..orderBy([
            (t) => OrderingTerm(expression: t.date, mode: OrderingMode.desc)
          ])
          ..limit(limit))
        .watch();
  }

  Future<int> insertTransaction(TransactionsCompanion txn) {
    return into(transactions).insert(txn);
  }

  Future<bool> updateTransaction(Transaction txn) {
    return update(transactions).replace(txn);
  }

  Future<int> deleteTransaction(int id) {
    return (delete(transactions)..where((t) => t.id.equals(id))).go();
  }

  // ── Aggregation Queries ──

  Future<double> getTotalByType(String type, DateTime start, DateTime end) async {
    final query = selectOnly(transactions)
      ..addColumns([transactions.amount.sum()])
      ..where(transactions.type.equals(type) &
          transactions.date.isBetweenValues(start, end));
    final result = await query.getSingle();
    return result.read(transactions.amount.sum()) ?? 0.0;
  }

  Future<Map<int, double>> getCategoryTotals(
      String type, DateTime start, DateTime end) async {
    final query = selectOnly(transactions)
      ..addColumns([transactions.categoryId, transactions.amount.sum()])
      ..where(transactions.type.equals(type) &
          transactions.date.isBetweenValues(start, end))
      ..groupBy([transactions.categoryId]);
    
    final results = await query.get();
    final map = <int, double>{};
    for (final row in results) {
      final catId = row.read(transactions.categoryId);
      final total = row.read(transactions.amount.sum());
      if (catId != null) {
        map[catId] = total ?? 0.0;
      }
    }
    return map;
  }

  Future<List<Map<String, dynamic>>> getDailyTotals(
      DateTime start, DateTime end) async {
    final txns = await getTransactionsByDateRange(start, end);
    final Map<String, Map<String, double>> dailyMap = {};

    for (final txn in txns) {
      final dateKey =
          '${txn.date.year}-${txn.date.month.toString().padLeft(2, '0')}-${txn.date.day.toString().padLeft(2, '0')}';
      dailyMap.putIfAbsent(dateKey, () => {'credit': 0.0, 'debit': 0.0});
      dailyMap[dateKey]![txn.type] =
          (dailyMap[dateKey]![txn.type] ?? 0.0) + txn.amount;
    }

    return dailyMap.entries.map((e) {
      return {
        'date': e.key,
        'credit': e.value['credit'] ?? 0.0,
        'debit': e.value['debit'] ?? 0.0,
      };
    }).toList()
      ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
  }

  Future<List<Map<String, dynamic>>> getMonthlyTotals(
      DateTime start, DateTime end) async {
    final txns = await getTransactionsByDateRange(start, end);
    final Map<String, Map<String, double>> monthlyMap = {};

    for (final txn in txns) {
      final key =
          '${txn.date.year}-${txn.date.month.toString().padLeft(2, '0')}';
      monthlyMap.putIfAbsent(key, () => {'credit': 0.0, 'debit': 0.0});
      monthlyMap[key]![txn.type] =
          (monthlyMap[key]![txn.type] ?? 0.0) + txn.amount;
    }

    return monthlyMap.entries.map((e) {
      return {
        'date': e.key,
        'credit': e.value['credit'] ?? 0.0,
        'debit': e.value['debit'] ?? 0.0,
      };
    }).toList()
      ..sort((a, b) => (a['date'] as String).compareTo(b['date'] as String));
  }

  // ── Budget Queries ──

  Future<List<Budget>> getBudgetsForMonth(int monthYear) {
    return (select(budgets)..where((b) => b.monthYear.equals(monthYear)))
        .get();
  }

  Future<int> insertBudget(BudgetsCompanion budget) {
    return into(budgets).insert(budget);
  }

  Future<int> deleteBudget(int id) {
    return (delete(budgets)..where((b) => b.id.equals(id))).go();
  }

  // ── Backup / Restore ──
  
  Future<String> exportBackup() async {
    final cats = await select(categories).get();
    final txns = await select(transactions).get();
    
    final map = {
      'categories': cats.map((c) => {
        'id': c.id,
        'name': c.name,
        'iconName': c.iconName,
        'color': c.color,
        'type': c.type,
        'isDefault': c.isDefault,
        'createdAt': c.createdAt.millisecondsSinceEpoch,
      }).toList(),
      'transactions': txns.map((t) => {
        'id': t.id,
        'categoryId': t.categoryId,
        'type': t.type,
        'amount': t.amount,
        'description': t.description,
        'paymentMode': t.paymentMode,
        'date': t.date.millisecondsSinceEpoch,
        'createdAt': t.createdAt.millisecondsSinceEpoch,
        'updatedAt': t.updatedAt?.millisecondsSinceEpoch,
      }).toList(),
    };
    return jsonEncode(map);
  }

  Future<void> importBackup(String jsonStr) async {
    final map = jsonDecode(jsonStr) as Map<String, dynamic>;
    final cats = (map['categories'] as List).cast<Map<String, dynamic>>();
    final txns = (map['transactions'] as List).cast<Map<String, dynamic>>();

    await transaction(() async {
      await delete(transactions).go();
      await delete(categories).go();

      for (final c in cats) {
        await into(categories).insert(CategoriesCompanion.insert(
          id: Value(c['id'] as int),
          name: c['name'] as String,
          iconName: Value(c['iconName'] as String),
          color: c['color'] as int,
          type: c['type'] as String,
          isDefault: Value(c['isDefault'] as bool),
          createdAt: Value(DateTime.fromMillisecondsSinceEpoch(c['createdAt'] as int)),
        ), mode: InsertMode.insertOrReplace);
      }

      for (final t in txns) {
        await into(transactions).insert(TransactionsCompanion.insert(
          id: Value(t['id'] as int),
          categoryId: t['categoryId'] as int,
          type: t['type'] as String,
          amount: (t['amount'] as num).toDouble(),
          description: Value(t['description'] as String?),
          paymentMode: Value(t['paymentMode'] as String),
          date: DateTime.fromMillisecondsSinceEpoch(t['date'] as int),
          createdAt: Value(DateTime.fromMillisecondsSinceEpoch(t['createdAt'] as int)),
          updatedAt: Value(t['updatedAt'] != null ? DateTime.fromMillisecondsSinceEpoch(t['updatedAt'] as int) : null),
        ), mode: InsertMode.insertOrReplace);
      }
    });
  }
}


LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File('${dbFolder.path}/${AppConstants.dbName}');
    return NativeDatabase.createInBackground(file);
  });
}

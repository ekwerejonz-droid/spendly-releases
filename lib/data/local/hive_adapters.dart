import 'package:hive/hive.dart';

import '../../models/budget.dart';
import '../../models/expense.dart';
import '../../models/recurring_expense.dart';

/// Hand-written Hive adapters. Each model already exposes [toMap]/[fromMap],
/// so the adapters simply persist that map — no codegen step required.

class ExpenseAdapter extends TypeAdapter<Expense> {
  @override
  final int typeId = 1;

  @override
  Expense read(BinaryReader reader) {
    final map = Map<String, dynamic>.from(reader.readMap());
    return Expense.fromMap(map);
  }

  @override
  void write(BinaryWriter writer, Expense obj) {
    writer.writeMap(obj.toMap());
  }
}

class BudgetAdapter extends TypeAdapter<Budget> {
  @override
  final int typeId = 2;

  @override
  Budget read(BinaryReader reader) {
    final map = Map<String, dynamic>.from(reader.readMap());
    return Budget.fromMap(map);
  }

  @override
  void write(BinaryWriter writer, Budget obj) {
    writer.writeMap(obj.toMap());
  }
}

class RecurringExpenseAdapter extends TypeAdapter<RecurringExpense> {
  @override
  final int typeId = 3;

  @override
  RecurringExpense read(BinaryReader reader) {
    final map = Map<String, dynamic>.from(reader.readMap());
    return RecurringExpense.fromMap(map);
  }

  @override
  void write(BinaryWriter writer, RecurringExpense obj) {
    writer.writeMap(obj.toMap());
  }
}

/// Registers every adapter exactly once. Safe to call more than once.
void registerHiveAdapters() {
  if (!Hive.isAdapterRegistered(1)) Hive.registerAdapter(ExpenseAdapter());
  if (!Hive.isAdapterRegistered(2)) Hive.registerAdapter(BudgetAdapter());
  if (!Hive.isAdapterRegistered(3)) {
    Hive.registerAdapter(RecurringExpenseAdapter());
  }
}

/// Box names used across the app.
class HiveBoxes {
  const HiveBoxes._();

  static const expenses = 'expenses';
  static const budgets = 'budgets';
  static const recurringExpenses = 'recurring_expenses';
  static const syncQueue = 'sync_queue';
}

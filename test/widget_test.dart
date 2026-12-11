import 'package:finanzapp/database/database_helper.dart';
import 'package:finanzapp/models/savings_goal_model.dart';
import 'package:finanzapp/models/transaction_model.dart';
import 'package:finanzapp/screens/login_screen.dart';
import 'package:finanzapp/theme/app_theme.dart';
import 'package:finanzapp/utils/currency_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('CurrencyHelper COP', () {
    test('Formatea y parsea Pesos Colombianos correctamente', () {
      expect(CurrencyHelper.formatCOP(1500000), contains('1.500.000'));
      expect(CurrencyHelper.formatCOP(1500000, showCode: true), endsWith('COP'));
      expect(CurrencyHelper.parseAmount('1.500.000'), 1500000);
      expect(CurrencyHelper.parseAmount('50.000'), 50000);
      expect(CurrencyHelper.parseAmount('250000'), 250000);
    });
  });

  group('DatabaseHelper Auth & CRUD SQLite (COP)', () {
    late Database db;
    late DatabaseHelper dbHelper;

    setUp(() async {
      db = await databaseFactoryFfi.openDatabase(
        inMemoryDatabasePath,
        options: OpenDatabaseOptions(
          version: 2,
          onConfigure: (db) async {
            await db.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: DatabaseHelper.createTables,
        ),
      );
      dbHelper = DatabaseHelper.forTest(db);
    });

    tearDown(() async {
      await dbHelper.close();
    });

    test('Login con usuario demo y datos iniciales en COP', () async {
      final user = await dbHelper.loginUser(
        email: 'demo@finanzapp.com',
        password: '123456',
      );
      expect(user, isNotNull);

      final summary = await dbHelper.getFinancialSummary(user!.id!);
      expect(summary.totalIncome, greaterThan(1000000));

      final demoGoals = await dbHelper.getGoals(user.id!);
      expect(demoGoals.length, 3);
    });

    test('CRUD completo de transactions, goals, perfil y estadísticas', () async {
      final user = await dbHelper.registerUser(
        name: 'Laura Gómez',
        email: 'laura@test.com',
        password: 'password123',
      );
      expect(user.id, isNotNull);

      // UPDATE user profile
      await dbHelper.updateUserName(
        userId: user.id!,
        newName: 'Laura Gómez Silva',
      );
      final refreshedUser = await dbHelper.getUserById(user.id!);
      expect(refreshedUser?.name, 'Laura Gómez Silva');

      // INSERT transaction
      final txId = await dbHelper.insertTransaction(
        TransactionModel(
          userId: user.id!,
          title: 'Mercado semanal',
          description: 'Compras en supermercado',
          amount: 320000,
          type: 'expense',
          category: 'Alimentación',
          date: DateTime(2026, 12, 10),
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
      expect(txId, greaterThan(0));

      // SELECT + GROUP BY stats
      final categories = await dbHelper.getCategoryTotals(
        userId: user.id!,
        type: 'expense',
      );
      expect(categories.length, 1);
      expect(categories.first.total, 320000);

      // UPDATE transaction
      final tx = await dbHelper.getTransactionById(txId);
      await dbHelper.updateTransaction(tx!.copyWith(amount: 400000));
      final updatedTx = await dbHelper.getTransactionById(txId);
      expect(updatedTx?.amount, 400000);

      // DELETE transaction
      final deletedTx = await dbHelper.deleteTransaction(
        id: txId,
        userId: user.id!,
      );
      expect(deletedTx, 1);

      // CRUD Metas de ahorro (savings_goals)
      final goalId = await dbHelper.insertGoal(
        SavingsGoalModel(
          userId: user.id!,
          name: 'Viaje a Medellín',
          targetAmount: 1800000,
          currentAmount: 500000,
          iconKey: 'flight',
          colorValue: 0xFF0EA5E9,
          deadline: DateTime(2027, 6, 1),
          createdAt: DateTime.now().toIso8601String(),
        ),
      );
      expect(goalId, greaterThan(0));

      // Abonar (UPDATE incremental)
      await dbHelper.addContributionToGoal(
        goalId: goalId,
        userId: user.id!,
        amountToAdd: 300000,
      );
      var goals = await dbHelper.getGoals(user.id!);
      expect(goals.first.currentAmount, 800000);

      // DELETE goal
      final deletedGoal = await dbHelper.deleteGoal(
        id: goalId,
        userId: user.id!,
      );
      expect(deletedGoal, 1);
      goals = await dbHelper.getGoals(user.id!);
      expect(goals, isEmpty);
    });
  });

  testWidgets('LoginScreen muestra branding COP y controles', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const LoginScreen(),
      ),
    );

    expect(find.text('FinanzApp'), findsOneWidget);
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });
}

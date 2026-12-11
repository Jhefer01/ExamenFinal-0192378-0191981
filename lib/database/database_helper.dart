import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../models/savings_goal_model.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';

class CategoryTotal {
  final String category;
  final double total;
  final int count;

  const CategoryTotal({
    required this.category,
    required this.total,
    required this.count,
  });
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._internal();
  static const String _dbName = 'finanzapp_cop_v2.db';
  static const int _dbVersion = 2;

  Database? _database;

  DatabaseHelper._internal();

  /// Constructor para pruebas unitarias con base de datos aislada.
  DatabaseHelper.forTest(Database db) : _database = db;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final fullPath = p.join(dbPath, _dbName);

    return openDatabase(
      fullPath,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: createTables,
      onUpgrade: _onUpgrade,
    );
  }

  static Future<void> createTables(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        title TEXT NOT NULL,
        description TEXT DEFAULT '',
        amount REAL NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
        category TEXT NOT NULL,
        date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE savings_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        target_amount REAL NOT NULL,
        current_amount REAL NOT NULL DEFAULT 0,
        icon_key TEXT NOT NULL DEFAULT 'savings',
        color_value INTEGER NOT NULL DEFAULT 4284704497,
        deadline TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_transactions_user_date ON transactions (user_id, date DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_goals_user ON savings_goals (user_id)',
    );

    await _seedDemoData(db);
  }

  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS savings_goals (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL,
          name TEXT NOT NULL,
          target_amount REAL NOT NULL,
          current_amount REAL NOT NULL DEFAULT 0,
          icon_key TEXT NOT NULL DEFAULT 'savings',
          color_value INTEGER NOT NULL DEFAULT 4284704497,
          deadline TEXT NOT NULL,
          created_at TEXT NOT NULL,
          FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
        )
      ''');
    }
  }

  static String hashPassword(String password) {
    final bytes = utf8.encode('finanzapp_salt::$password');
    return sha256.convert(bytes).toString();
  }

  static Future<void> _seedDemoData(Database db) async {
    final now = DateTime.now();
    final demoUserId = await db.insert('users', {
      'name': 'Usuario Demo',
      'email': 'demo@finanzapp.com',
      'password_hash': hashPassword('123456'),
      'created_at': now.toIso8601String(),
    });

    // Movimientos de ejemplo realistas en Pesos Colombianos (COP)
    final sampleTransactions = [
      {
        'user_id': demoUserId,
        'title': 'Salario mensual',
        'description': 'Nómina principal depositada',
        'amount': 3800000.0,
        'type': 'income',
        'category': 'Salario',
        'date': now.subtract(const Duration(days: 6)).toIso8601String(),
        'created_at': now.toIso8601String(),
      },
      {
        'user_id': demoUserId,
        'title': 'Proyecto App Flutter',
        'description': 'Entrega freelance cliente local',
        'amount': 1250000.0,
        'type': 'income',
        'category': 'Freelance',
        'date': now.subtract(const Duration(days: 3)).toIso8601String(),
        'created_at': now.toIso8601String(),
      },
      {
        'user_id': demoUserId,
        'title': 'Arriendo apartamento',
        'description': 'Canon mensual + administración',
        'amount': 1350000.0,
        'type': 'expense',
        'category': 'Vivienda',
        'date': now.subtract(const Duration(days: 5)).toIso8601String(),
        'created_at': now.toIso8601String(),
      },
      {
        'user_id': demoUserId,
        'title': 'Mercado quincenal',
        'description': 'Frutas, verduras y despensa',
        'amount': 485000.0,
        'type': 'expense',
        'category': 'Alimentación',
        'date': now.subtract(const Duration(days: 4)).toIso8601String(),
        'created_at': now.toIso8601String(),
      },
      {
        'user_id': demoUserId,
        'title': 'Servicios públicos',
        'description': 'Energía, agua, gas e internet fibra',
        'amount': 275000.0,
        'type': 'expense',
        'category': 'Servicios',
        'date': now.subtract(const Duration(days: 2)).toIso8601String(),
        'created_at': now.toIso8601String(),
      },
      {
        'user_id': demoUserId,
        'title': 'Gasolina y transporte',
        'description': 'Tanqueada + recarga tarjeta transporte',
        'amount': 195000.0,
        'type': 'expense',
        'category': 'Transporte',
        'date': now.subtract(const Duration(days: 1)).toIso8601String(),
        'created_at': now.toIso8601String(),
      },
      {
        'user_id': demoUserId,
        'title': 'Cine y cena fin de semana',
        'description': 'Salida con amigos',
        'amount': 135000.0,
        'type': 'expense',
        'category': 'Entretenimiento',
        'date': now.toIso8601String(),
        'created_at': now.toIso8601String(),
      },
    ];

    for (final tx in sampleTransactions) {
      await db.insert('transactions', tx);
    }

    // Metas de ahorro de ejemplo en Pesos Colombianos (COP)
    final sampleGoals = [
      {
        'user_id': demoUserId,
        'name': 'Fondo de emergencia',
        'target_amount': 5000000.0,
        'current_amount': 3150000.0,
        'icon_key': 'shield',
        'color_value': 0xFF10B981,
        'deadline': now.add(const Duration(days: 150)).toIso8601String(),
        'created_at': now.toIso8601String(),
      },
      {
        'user_id': demoUserId,
        'name': 'Viaje a San Andrés',
        'target_amount': 2400000.0,
        'current_amount': 1320000.0,
        'icon_key': 'flight',
        'color_value': 0xFF0EA5E9,
        'deadline': now.add(const Duration(days: 90)).toIso8601String(),
        'created_at': now.toIso8601String(),
      },
      {
        'user_id': demoUserId,
        'name': 'Nuevo portátil',
        'target_amount': 4200000.0,
        'current_amount': 1050000.0,
        'icon_key': 'laptop',
        'color_value': 0xFF6366F1,
        'deadline': now.add(const Duration(days: 210)).toIso8601String(),
        'created_at': now.toIso8601String(),
      },
    ];

    for (final goal in sampleGoals) {
      await db.insert('savings_goals', goal);
    }
  }

  // ===========================================================================
  // AUTENTICACIÓN Y PERFIL (USERS)
  // ===========================================================================

  /// INSERT: Registra un nuevo usuario en la base de datos local SQLite.
  Future<UserModel> registerUser({
    required String name,
    required String email,
    required String password,
  }) async {
    final db = await database;
    final normalizedEmail = email.trim().toLowerCase();

    final existing = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [normalizedEmail],
      limit: 1,
    );

    if (existing.isNotEmpty) {
      throw Exception('Ya existe una cuenta registrada con ese correo.');
    }

    final user = UserModel(
      name: name.trim(),
      email: normalizedEmail,
      passwordHash: hashPassword(password),
      createdAt: DateTime.now().toIso8601String(),
    );

    final id = await db.insert('users', user.toMap());
    return UserModel(
      id: id,
      name: user.name,
      email: user.email,
      passwordHash: user.passwordHash,
      createdAt: user.createdAt,
    );
  }

  /// SELECT: Valida credenciales contra la tabla local `users`.
  Future<UserModel?> loginUser({
    required String email,
    required String password,
  }) async {
    final db = await database;
    final normalizedEmail = email.trim().toLowerCase();
    final hash = hashPassword(password);

    final result = await db.query(
      'users',
      where: 'email = ? AND password_hash = ?',
      whereArgs: [normalizedEmail, hash],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return UserModel.fromMap(result.first);
  }

  /// SELECT: Obtiene un usuario por su ID para restaurar la sesión.
  Future<UserModel?> getUserById(int id) async {
    final db = await database;
    final result = await db.query(
      'users',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return UserModel.fromMap(result.first);
  }

  /// UPDATE: Actualiza el nombre del usuario en la tabla `users`.
  Future<int> updateUserName({
    required int userId,
    required String newName,
  }) async {
    final db = await database;
    return db.update(
      'users',
      {'name': newName.trim()},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  // ===========================================================================
  // CRUD DE MOVIMIENTOS FINANCIEROS (TRANSACTIONS)
  // ===========================================================================

  /// INSERT: Crea un nuevo movimiento en SQLite.
  Future<int> insertTransaction(TransactionModel transaction) async {
    final db = await database;
    return db.insert(
      'transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// SELECT: Consulta movimientos del usuario con filtro por tipo y búsqueda.
  Future<List<TransactionModel>> getTransactions({
    required int userId,
    String? typeFilter, // 'income', 'expense' o null para todos
    String? searchQuery,
  }) async {
    final db = await database;
    final whereClauses = <String>['user_id = ?'];
    final whereArgs = <Object?>[userId];

    if (typeFilter != null && (typeFilter == 'income' || typeFilter == 'expense')) {
      whereClauses.add('type = ?');
      whereArgs.add(typeFilter);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final pattern = '%${searchQuery.trim().toLowerCase()}%';
      whereClauses.add(
        '(LOWER(title) LIKE ? OR LOWER(description) LIKE ? OR LOWER(category) LIKE ?)',
      );
      whereArgs.addAll([pattern, pattern, pattern]);
    }

    final rows = await db.query(
      'transactions',
      where: whereClauses.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'date DESC, id DESC',
    );

    return rows.map(TransactionModel.fromMap).toList();
  }

  /// SELECT: Obtiene un movimiento específico por ID.
  Future<TransactionModel?> getTransactionById(int id) async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return TransactionModel.fromMap(rows.first);
  }

  /// SELECT (Agregado): Calcula el total de ingresos, gastos y balance.
  Future<FinancialSummary> getFinancialSummary(int userId) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expense
      FROM transactions
      WHERE user_id = ?
    ''', [userId]);

    if (rows.isEmpty) {
      return const FinancialSummary(totalIncome: 0, totalExpense: 0);
    }

    final row = rows.first;
    return FinancialSummary(
      totalIncome: (row['total_income'] as num).toDouble(),
      totalExpense: (row['total_expense'] as num).toDouble(),
    );
  }

  /// SELECT (GROUP BY): Obtiene totales agrupados por categoría para gráficos.
  Future<List<CategoryTotal>> getCategoryTotals({
    required int userId,
    required String type,
  }) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT
        category,
        SUM(amount) AS total,
        COUNT(*) AS count
      FROM transactions
      WHERE user_id = ? AND type = ?
      GROUP BY category
      ORDER BY total DESC
    ''', [userId, type]);

    return rows
        .map(
          (row) => CategoryTotal(
            category: row['category'] as String,
            total: (row['total'] as num).toDouble(),
            count: (row['count'] as num).toInt(),
          ),
        )
        .toList();
  }

  /// UPDATE: Actualiza un movimiento existente en SQLite.
  Future<int> updateTransaction(TransactionModel transaction) async {
    if (transaction.id == null) {
      throw ArgumentError('El movimiento debe tener un ID para poder actualizarse.');
    }
    final db = await database;
    return db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ? AND user_id = ?',
      whereArgs: [transaction.id, transaction.userId],
    );
  }

  /// DELETE: Elimina un movimiento de SQLite por ID.
  Future<int> deleteTransaction({
    required int id,
    required int userId,
  }) async {
    final db = await database;
    return db.delete(
      'transactions',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  // ===========================================================================
  // CRUD DE METAS DE AHORRO (SAVINGS_GOALS)
  // ===========================================================================

  /// INSERT: Crea una nueva meta de ahorro en SQLite.
  Future<int> insertGoal(SavingsGoalModel goal) async {
    final db = await database;
    return db.insert(
      'savings_goals',
      goal.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// SELECT: Lista todas las metas de ahorro del usuario.
  Future<List<SavingsGoalModel>> getGoals(int userId) async {
    final db = await database;
    final rows = await db.query(
      'savings_goals',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'deadline ASC, id DESC',
    );
    return rows.map(SavingsGoalModel.fromMap).toList();
  }

  /// UPDATE: Actualiza una meta de ahorro existente.
  Future<int> updateGoal(SavingsGoalModel goal) async {
    if (goal.id == null) {
      throw ArgumentError('La meta debe tener un ID para poder actualizarse.');
    }
    final db = await database;
    return db.update(
      'savings_goals',
      goal.toMap(),
      where: 'id = ? AND user_id = ?',
      whereArgs: [goal.id, goal.userId],
    );
  }

  /// UPDATE: Suma un abono en COP al monto ahorrado de una meta.
  Future<int> addContributionToGoal({
    required int goalId,
    required int userId,
    required double amountToAdd,
  }) async {
    final db = await database;
    return db.rawUpdate(
      '''
      UPDATE savings_goals
      SET current_amount = current_amount + ?
      WHERE id = ? AND user_id = ?
      ''',
      [amountToAdd, goalId, userId],
    );
  }

  /// DELETE: Elimina una meta de ahorro por ID.
  Future<int> deleteGoal({
    required int id,
    required int userId,
  }) async {
    final db = await database;
    return db.delete(
      'savings_goals',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  Future<void> close() async {
    if (_database != null) {
      await _database!.close();
      _database = null;
    }
  }
}

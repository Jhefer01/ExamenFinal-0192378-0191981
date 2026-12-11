import 'package:flutter/material.dart';

class TransactionModel {
  final int? id;
  final int userId;
  final String title;
  final String description;
  final double amount;
  final String type; // 'income' | 'expense'
  final String category;
  final DateTime date;
  final String createdAt;

  const TransactionModel({
    this.id,
    required this.userId,
    required this.title,
    this.description = '',
    required this.amount,
    required this.type,
    required this.category,
    required this.date,
    required this.createdAt,
  });

  bool get isIncome => type == 'income';

  TransactionModel copyWith({
    int? id,
    int? userId,
    String? title,
    String? description,
    double? amount,
    String? type,
    String? category,
    DateTime? date,
    String? createdAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      title: title ?? this.title,
      description: description ?? this.description,
      amount: amount ?? this.amount,
      type: type ?? this.type,
      category: category ?? this.category,
      date: date ?? this.date,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'title': title.trim(),
      'description': description.trim(),
      'amount': amount,
      'type': type,
      'category': category,
      'date': date.toIso8601String(),
      'created_at': createdAt,
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      title: map['title'] as String,
      description: (map['description'] as String?) ?? '',
      amount: (map['amount'] as num).toDouble(),
      type: map['type'] as String,
      category: map['category'] as String,
      date: DateTime.parse(map['date'] as String),
      createdAt: map['created_at'] as String,
    );
  }
}

class FinancialSummary {
  final double totalIncome;
  final double totalExpense;

  const FinancialSummary({
    required this.totalIncome,
    required this.totalExpense,
  });

  double get balance => totalIncome - totalExpense;
}

class CategoryOption {
  final String name;
  final IconData icon;
  final Color color;
  final String type; // 'income' | 'expense'

  const CategoryOption({
    required this.name,
    required this.icon,
    required this.color,
    required this.type,
  });

  static const List<CategoryOption> incomeCategories = [
    CategoryOption(
      name: 'Salario',
      icon: Icons.account_balance_wallet_rounded,
      color: Color(0xFF10B981),
      type: 'income',
    ),
    CategoryOption(
      name: 'Freelance',
      icon: Icons.laptop_mac_rounded,
      color: Color(0xFF0EA5E9),
      type: 'income',
    ),
    CategoryOption(
      name: 'Inversiones',
      icon: Icons.trending_up_rounded,
      color: Color(0xFF6366F1),
      type: 'income',
    ),
    CategoryOption(
      name: 'Ventas',
      icon: Icons.storefront_rounded,
      color: Color(0xFF14B8A6),
      type: 'income',
    ),
    CategoryOption(
      name: 'Otros ingresos',
      icon: Icons.savings_rounded,
      color: Color(0xFF8B5CF6),
      type: 'income',
    ),
  ];

  static const List<CategoryOption> expenseCategories = [
    CategoryOption(
      name: 'Alimentación',
      icon: Icons.restaurant_rounded,
      color: Color(0xFFF97316),
      type: 'expense',
    ),
    CategoryOption(
      name: 'Transporte',
      icon: Icons.directions_car_rounded,
      color: Color(0xFF3B82F6),
      type: 'expense',
    ),
    CategoryOption(
      name: 'Vivienda',
      icon: Icons.home_rounded,
      color: Color(0xFF8B5CF6),
      type: 'expense',
    ),
    CategoryOption(
      name: 'Servicios',
      icon: Icons.bolt_rounded,
      color: Color(0xFFEAB308),
      type: 'expense',
    ),
    CategoryOption(
      name: 'Salud',
      icon: Icons.medical_services_rounded,
      color: Color(0xFFEF4444),
      type: 'expense',
    ),
    CategoryOption(
      name: 'Educación',
      icon: Icons.school_rounded,
      color: Color(0xFF06B6D4),
      type: 'expense',
    ),
    CategoryOption(
      name: 'Entretenimiento',
      icon: Icons.movie_rounded,
      color: Color(0xFFEC4899),
      type: 'expense',
    ),
    CategoryOption(
      name: 'Otros gastos',
      icon: Icons.shopping_bag_rounded,
      color: Color(0xFF64748B),
      type: 'expense',
    ),
  ];

  static List<CategoryOption> forType(String type) {
    return type == 'income' ? incomeCategories : expenseCategories;
  }

  static CategoryOption find(String name, String type) {
    final all = [...incomeCategories, ...expenseCategories];
    for (final item in all) {
      if (item.name == name) return item;
    }
    return type == 'income' ? incomeCategories.last : expenseCategories.last;
  }
}

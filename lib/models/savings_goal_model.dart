import 'package:flutter/material.dart';

class SavingsGoalModel {
  final int? id;
  final int userId;
  final String name;
  final double targetAmount;
  final double currentAmount;
  final String iconKey;
  final int colorValue;
  final DateTime deadline;
  final String createdAt;

  const SavingsGoalModel({
    this.id,
    required this.userId,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.iconKey,
    required this.colorValue,
    required this.deadline,
    required this.createdAt,
  });

  double get progress {
    if (targetAmount <= 0) return 0;
    return (currentAmount / targetAmount).clamp(0.0, 1.0);
  }

  double get remaining => (targetAmount - currentAmount).clamp(0, double.infinity);

  bool get isCompleted => currentAmount >= targetAmount && targetAmount > 0;

  Color get color => Color(colorValue);

  IconData get icon => GoalStyleOption.iconFor(iconKey);

  SavingsGoalModel copyWith({
    int? id,
    int? userId,
    String? name,
    double? targetAmount,
    double? currentAmount,
    String? iconKey,
    int? colorValue,
    DateTime? deadline,
    String? createdAt,
  }) {
    return SavingsGoalModel(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      iconKey: iconKey ?? this.iconKey,
      colorValue: colorValue ?? this.colorValue,
      deadline: deadline ?? this.deadline,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'user_id': userId,
      'name': name.trim(),
      'target_amount': targetAmount,
      'current_amount': currentAmount,
      'icon_key': iconKey,
      'color_value': colorValue,
      'deadline': deadline.toIso8601String(),
      'created_at': createdAt,
    };
  }

  factory SavingsGoalModel.fromMap(Map<String, dynamic> map) {
    return SavingsGoalModel(
      id: map['id'] as int?,
      userId: map['user_id'] as int,
      name: map['name'] as String,
      targetAmount: (map['target_amount'] as num).toDouble(),
      currentAmount: (map['current_amount'] as num).toDouble(),
      iconKey: (map['icon_key'] as String?) ?? 'savings',
      colorValue: (map['color_value'] as int?) ?? 0xFF6366F1,
      deadline: DateTime.parse(map['deadline'] as String),
      createdAt: map['created_at'] as String,
    );
  }
}

class GoalStyleOption {
  final String key;
  final String label;
  final IconData icon;
  final Color color;

  const GoalStyleOption({
    required this.key,
    required this.label,
    required this.icon,
    required this.color,
  });

  static const List<GoalStyleOption> options = [
    GoalStyleOption(
      key: 'shield',
      label: 'Emergencia',
      icon: Icons.shield_rounded,
      color: Color(0xFF10B981),
    ),
    GoalStyleOption(
      key: 'flight',
      label: 'Viaje',
      icon: Icons.flight_takeoff_rounded,
      color: Color(0xFF0EA5E9),
    ),
    GoalStyleOption(
      key: 'laptop',
      label: 'Tecnología',
      icon: Icons.laptop_mac_rounded,
      color: Color(0xFF6366F1),
    ),
    GoalStyleOption(
      key: 'car',
      label: 'Vehículo',
      icon: Icons.two_wheeler_rounded,
      color: Color(0xFFF97316),
    ),
    GoalStyleOption(
      key: 'home',
      label: 'Vivienda',
      icon: Icons.home_work_rounded,
      color: Color(0xFF8B5CF6),
    ),
    GoalStyleOption(
      key: 'school',
      label: 'Estudio',
      icon: Icons.school_rounded,
      color: Color(0xFFEC4899),
    ),
    GoalStyleOption(
      key: 'savings',
      label: 'Ahorro',
      icon: Icons.savings_rounded,
      color: Color(0xFF14B8A6),
    ),
  ];

  static IconData iconFor(String key) {
    for (final opt in options) {
      if (opt.key == key) return opt.icon;
    }
    return Icons.savings_rounded;
  }
}

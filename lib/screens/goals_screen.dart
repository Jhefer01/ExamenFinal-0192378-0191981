import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/savings_goal_model.dart';
import '../theme/app_theme.dart';
import '../utils/currency_helper.dart';

class GoalsScreen extends StatefulWidget {
  final int userId;

  const GoalsScreen({super.key, required this.userId});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  List<SavingsGoalModel> _goals = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadGoals();
  }

  Future<void> _loadGoals() async {
    setState(() => _isLoading = true);
    try {
      final list = await DatabaseHelper.instance.getGoals(widget.userId);
      if (!mounted) return;
      setState(() => _goals = list);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _showGoalFormDialog({SavingsGoalModel? existing}) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final targetCtrl = TextEditingController(
      text: existing != null ? existing.targetAmount.round().toString() : '',
    );
    final currentCtrl = TextEditingController(
      text: existing != null ? existing.currentAmount.round().toString() : '0',
    );
    String iconKey = existing?.iconKey ?? GoalStyleOption.options.first.key;
    int colorValue =
        existing?.colorValue ?? GoalStyleOption.options.first.color.toARGB32();
    DateTime deadline =
        existing?.deadline ?? DateTime.now().add(const Duration(days: 90));

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                22,
                20,
                22,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 42,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppTheme.borderColor(ctx),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        existing == null
                            ? 'Nueva meta de ahorro'
                            : 'Editar meta de ahorro',
                        style: TextStyle(
                          color: AppTheme.primaryText(ctx),
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: nameCtrl,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          labelText: 'Nombre de la meta',
                          hintText: 'Ej. Viaje a Cartagena, Moto, Fondo...',
                          prefixIcon: Icon(Icons.flag_rounded),
                        ),
                        validator: (v) =>
                            v == null || v.trim().isEmpty ? 'Requerido' : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: targetCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Meta objetivo (COP)',
                          hintText: 'Ej. 2000000',
                          prefixIcon: Icon(Icons.savings_outlined),
                        ),
                        validator: (v) {
                          final val = CurrencyHelper.parseAmount(v ?? '');
                          if (val == null || val <= 0) {
                            return 'Ingresa un monto válido en COP';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: currentCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Ahorro inicial (COP)',
                          hintText: '0',
                          prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                        ),
                        validator: (v) {
                          final val = CurrencyHelper.parseAmount(v ?? '');
                          if (val == null || val < 0) {
                            return 'Monto inválido';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: ctx,
                            initialDate: deadline,
                            firstDate: DateTime.now().subtract(
                              const Duration(days: 365),
                            ),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            setModalState(() => deadline = picked);
                          }
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Fecha objetivo',
                            prefixIcon: Icon(Icons.event_rounded),
                          ),
                          child: Text(
                            DateFormat('dd/MM/yyyy').format(deadline),
                            style: TextStyle(
                              color: AppTheme.primaryText(ctx),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Ícono y color',
                        style: TextStyle(
                          color: AppTheme.primaryText(ctx),
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: GoalStyleOption.options.map((opt) {
                          final selected = iconKey == opt.key;
                          return ChoiceChip(
                            selected: selected,
                            showCheckmark: false,
                            avatar: Icon(
                              opt.icon,
                              size: 18,
                              color: selected ? Colors.white : opt.color,
                            ),
                            label: Text(opt.label),
                            selectedColor: opt.color,
                            labelStyle: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : AppTheme.primaryText(ctx),
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                            onSelected: (_) {
                              setModalState(() {
                                iconKey = opt.key;
                                colorValue = opt.color.toARGB32();
                              });
                            },
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 22),
                      ElevatedButton.icon(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          final target =
                              CurrencyHelper.parseAmount(targetCtrl.text) ?? 0;
                          final current =
                              CurrencyHelper.parseAmount(currentCtrl.text) ?? 0;

                          if (existing == null) {
                            await DatabaseHelper.instance.insertGoal(
                              SavingsGoalModel(
                                userId: widget.userId,
                                name: nameCtrl.text.trim(),
                                targetAmount: target,
                                currentAmount: current,
                                iconKey: iconKey,
                                colorValue: colorValue,
                                deadline: deadline,
                                createdAt: DateTime.now().toIso8601String(),
                              ),
                            );
                          } else {
                            await DatabaseHelper.instance.updateGoal(
                              existing.copyWith(
                                name: nameCtrl.text.trim(),
                                targetAmount: target,
                                currentAmount: current,
                                iconKey: iconKey,
                                colorValue: colorValue,
                                deadline: deadline,
                              ),
                            );
                          }
                          if (ctx.mounted) Navigator.of(ctx).pop(true);
                        },
                        icon: Icon(
                          existing == null
                              ? Icons.add_circle_outline_rounded
                              : Icons.save_rounded,
                        ),
                        label: Text(
                          existing == null
                              ? 'Crear meta (INSERT)'
                              : 'Guardar cambios (UPDATE)',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    nameCtrl.dispose();
    targetCtrl.dispose();
    currentCtrl.dispose();

    if (saved == true) {
      await _loadGoals();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            existing == null
                ? 'Meta creada en SQLite.'
                : 'Meta actualizada correctamente.',
          ),
          backgroundColor: AppTheme.income,
        ),
      );
    }
  }

  Future<void> _showContributeDialog(SavingsGoalModel goal) async {
    final amountCtrl = TextEditingController();
    const quickAmounts = [50000, 100000, 250000, 500000];

    final added = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text('Abonar a "${goal.name}"'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Faltan ${CurrencyHelper.formatCOP(goal.remaining, showCode: true)}',
              style: TextStyle(
                color: AppTheme.secondaryText(ctx),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Monto a abonar (COP)',
                hintText: 'Ej. 100000',
                prefixIcon: Icon(Icons.add_card_rounded),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: quickAmounts.map((val) {
                return ActionChip(
                  label: Text('+${CurrencyHelper.formatCompactCOP(val)}'),
                  onPressed: () {
                    amountCtrl.text = val.toString();
                  },
                );
              }).toList(),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              final parsed = CurrencyHelper.parseAmount(amountCtrl.text);
              if (parsed != null && parsed > 0) {
                Navigator.of(ctx).pop(parsed);
              }
            },
            child: const Text('Abonar'),
          ),
        ],
      ),
    );

    amountCtrl.dispose();

    if (added != null && goal.id != null) {
      await DatabaseHelper.instance.addContributionToGoal(
        goalId: goal.id!,
        userId: widget.userId,
        amountToAdd: added,
      );
      await _loadGoals();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Abonaste ${CurrencyHelper.formatCOP(added)} a ${goal.name}.',
          ),
          backgroundColor: AppTheme.income,
        ),
      );
    }
  }

  Future<void> _deleteGoal(SavingsGoalModel goal) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Eliminar meta'),
        content: Text('¿Deseas eliminar la meta "${goal.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.expense),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true && goal.id != null) {
      await DatabaseHelper.instance.deleteGoal(
        id: goal.id!,
        userId: widget.userId,
      );
      await _loadGoals();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Meta eliminada.'),
          backgroundColor: AppTheme.expense,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalSaved = _goals.fold<double>(0, (s, g) => s + g.currentAmount);
    final totalTarget = _goals.fold<double>(0, (s, g) => s + g.targetAmount);
    final overallProgress =
        totalTarget > 0 ? (totalSaved / totalTarget).clamp(0.0, 1.0) : 0.0;

    return RefreshIndicator(
      onRefresh: _loadGoals,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Metas de ahorro',
                      style: TextStyle(
                        color: AppTheme.primaryText(context),
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'CRUD independiente en tabla SQLite `savings_goals`',
                      style: TextStyle(
                        color: AppTheme.secondaryText(context),
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                onPressed: () => _showGoalFormDialog(),
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Nueva'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          // Resumen global de metas
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0F766E), Color(0xFF0EA5E9)],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0EA5E9).withValues(alpha: 0.28),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Total ahorrado en metas',
                  style: TextStyle(
                    color: Color(0xFFE0F2FE),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  CurrencyHelper.formatCOP(totalSaved, showCode: true),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.7,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Objetivo total: ${CurrencyHelper.formatCOP(totalTarget)} • ${(overallProgress * 100).toStringAsFixed(0)}% completado',
                  style: const TextStyle(
                    color: Color(0xFFCCFBF1),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: overallProgress,
                    minHeight: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.24),
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_goals.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(
                      Icons.flag_circle_outlined,
                      size: 58,
                      color: AppTheme.secondaryText(context).withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Aún no tienes metas de ahorro',
                      style: TextStyle(
                        color: AppTheme.primaryText(context),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Crea tu primera meta en Pesos Colombianos y hazle seguimiento.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppTheme.secondaryText(context),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._goals.map((goal) {
              final pct = (goal.progress * 100).round();
              return Card(
                margin: const EdgeInsets.only(bottom: 14),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: goal.color.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              goal.icon,
                              color: goal.color,
                              size: 24,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        goal.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppTheme.primaryText(context),
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    if (goal.isCompleted)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 3,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.income.withValues(
                                            alpha: 0.16,
                                          ),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: const Text(
                                          '¡Lograda!',
                                          style: TextStyle(
                                            color: AppTheme.income,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  'Meta: ${DateFormat('dd/MM/yyyy').format(goal.deadline)}',
                                  style: TextStyle(
                                    color: AppTheme.secondaryText(context),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Editar meta',
                            onPressed: () =>
                                _showGoalFormDialog(existing: goal),
                            icon: const Icon(
                              Icons.edit_rounded,
                              size: 19,
                              color: AppTheme.primaryLight,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Eliminar meta',
                            onPressed: () => _deleteGoal(goal),
                            icon: const Icon(
                              Icons.delete_rounded,
                              size: 19,
                              color: AppTheme.expense,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            CurrencyHelper.formatCOP(goal.currentAmount),
                            style: TextStyle(
                              color: goal.color,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            'de ${CurrencyHelper.formatCOP(goal.targetAmount)} ($pct%)',
                            style: TextStyle(
                              color: AppTheme.secondaryText(context),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: goal.progress,
                          minHeight: 9,
                          backgroundColor: AppTheme.borderColor(context),
                          valueColor: AlwaysStoppedAnimation(goal.color),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            goal.isCompleted
                                ? 'Objetivo alcanzado'
                                : 'Faltan ${CurrencyHelper.formatCOP(goal.remaining)}',
                            style: TextStyle(
                              color: AppTheme.secondaryText(context),
                              fontSize: 12,
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () => _showContributeDialog(goal),
                            icon: const Icon(Icons.add_rounded, size: 17),
                            label: const Text('Abonar'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

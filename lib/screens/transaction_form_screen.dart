import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../models/transaction_model.dart';
import '../theme/app_theme.dart';
import '../utils/currency_helper.dart';

class TransactionFormScreen extends StatefulWidget {
  final int userId;
  final TransactionModel? existingTransaction;
  final String initialType;

  const TransactionFormScreen({
    super.key,
    required this.userId,
    this.existingTransaction,
    this.initialType = 'expense',
  });

  bool get isEditing => existingTransaction != null;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _descriptionController = TextEditingController();

  late String _type;
  late String _selectedCategory;
  late DateTime _selectedDate;
  bool _isSaving = false;

  static const List<int> _quickCopAmounts = [
    20000,
    50000,
    100000,
    250000,
    500000,
    1000000,
  ];

  @override
  void initState() {
    super.initState();
    final tx = widget.existingTransaction;
    if (tx != null) {
      _type = tx.type;
      _selectedCategory = tx.category;
      _selectedDate = tx.date;
      _titleController.text = tx.title;
      _amountController.text = tx.amount.round().toString();
      _descriptionController.text = tx.description;
    } else {
      _type = widget.initialType;
      _selectedCategory = CategoryOption.forType(_type).first.name;
      _selectedDate = DateTime.now();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _onTypeChanged(String newType) {
    if (_type == newType) return;
    setState(() {
      _type = newType;
      final options = CategoryOption.forType(newType);
      if (!options.any((c) => c.name == _selectedCategory)) {
        _selectedCategory = options.first.name;
      }
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    final parsedAmount = CurrencyHelper.parseAmount(_amountController.text);
    if (parsedAmount == null || parsedAmount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ingresa un monto válido en COP mayor a 0.'),
          backgroundColor: AppTheme.expense,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      if (widget.isEditing) {
        final updated = widget.existingTransaction!.copyWith(
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          amount: parsedAmount,
          type: _type,
          category: _selectedCategory,
          date: _selectedDate,
        );
        await DatabaseHelper.instance.updateTransaction(updated);
      } else {
        final created = TransactionModel(
          userId: widget.userId,
          title: _titleController.text.trim(),
          description: _descriptionController.text.trim(),
          amount: parsedAmount,
          type: _type,
          category: _selectedCategory,
          date: _selectedDate,
          createdAt: DateTime.now().toIso8601String(),
        );
        await DatabaseHelper.instance.insertTransaction(created);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar: $e'),
          backgroundColor: AppTheme.expense,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = CategoryOption.forType(_type);
    final formattedDate = DateFormat('dd/MM/yyyy').format(_selectedDate);
    final previewAmount = CurrencyHelper.parseAmount(_amountController.text);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Editar movimiento' : 'Nuevo movimiento (COP)',
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Selector de tipo: Gasto / Ingreso
                    Container(
                      padding: const EdgeInsets.all(5),
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor(context),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppTheme.borderColor(context)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _TypeTab(
                              label: 'Gasto',
                              icon: Icons.north_east_rounded,
                              selected: _type == 'expense',
                              activeColor: AppTheme.expense,
                              onTap: () => _onTypeChanged('expense'),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: _TypeTab(
                              label: 'Ingreso',
                              icon: Icons.south_west_rounded,
                              selected: _type == 'income',
                              activeColor: AppTheme.income,
                              onTap: () => _onTypeChanged('income'),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    // Monto en Pesos Colombianos
                    TextFormField(
                      controller: _amountController,
                      onChanged: (_) => setState(() {}),
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                        color: _type == 'income'
                            ? AppTheme.income
                            : AppTheme.expense,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Monto en Pesos Colombianos (COP)',
                        hintText: 'Ej. 150000',
                        prefixIcon: Icon(
                          Icons.attach_money_rounded,
                          color: _type == 'income'
                              ? AppTheme.income
                              : AppTheme.expense,
                        ),
                        suffixText: 'COP',
                        helperText: previewAmount != null && previewAmount > 0
                            ? 'Vista previa: ${CurrencyHelper.formatCOP(previewAmount, showCode: true)}'
                            : null,
                      ),
                      validator: (value) {
                        final parsed = CurrencyHelper.parseAmount(value ?? '');
                        if (parsed == null || parsed <= 0) {
                          return 'Ingresa un monto válido en COP mayor a 0';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    // Chips de montos rápidos en COP
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _quickCopAmounts.map((val) {
                        return ActionChip(
                          label: Text(
                            CurrencyHelper.formatCompactCOP(val),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                          onPressed: () {
                            setState(() {
                              _amountController.text = val.toString();
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    // Título
                    TextFormField(
                      controller: _titleController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Concepto / Título',
                        hintText: 'Ej. Mercado D1, Arriendo, Salario...',
                        prefixIcon: Icon(Icons.title_rounded),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Ingresa un concepto para el movimiento';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    // Fecha
                    InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(16),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Fecha',
                          prefixIcon: Icon(Icons.calendar_today_rounded),
                          suffixIcon: Icon(Icons.chevron_right_rounded),
                        ),
                        child: Text(
                          formattedDate,
                          style: TextStyle(
                            color: AppTheme.primaryText(context),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Categoría',
                      style: TextStyle(
                        color: AppTheme.primaryText(context),
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((cat) {
                        final isSelected = _selectedCategory == cat.name;
                        return ChoiceChip(
                          selected: isSelected,
                          showCheckmark: false,
                          avatar: Icon(
                            cat.icon,
                            size: 18,
                            color: isSelected ? Colors.white : cat.color,
                          ),
                          label: Text(cat.name),
                          selectedColor: cat.color,
                          backgroundColor: AppTheme.cardColor(context),
                          side: BorderSide(
                            color: isSelected
                                ? cat.color
                                : AppTheme.borderColor(context),
                          ),
                          labelStyle: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : AppTheme.primaryText(context),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                          onSelected: (_) {
                            setState(() => _selectedCategory = cat.name);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    // Notas
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Notas (opcional)',
                        hintText: 'Agrega detalles adicionales...',
                        alignLabelWithHint: true,
                        prefixIcon: Padding(
                          padding: EdgeInsets.only(bottom: 42),
                          child: Icon(Icons.notes_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(height: 26),
                    ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveTransaction,
                      icon: _isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            )
                          : Icon(
                              widget.isEditing
                                  ? Icons.save_rounded
                                  : Icons.add_circle_outline_rounded,
                            ),
                      label: Text(
                        widget.isEditing
                            ? 'Guardar cambios (UPDATE)'
                            : 'Registrar movimiento (INSERT)',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TypeTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _TypeTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? Colors.white : AppTheme.secondaryText(context),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.white : AppTheme.secondaryText(context),
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

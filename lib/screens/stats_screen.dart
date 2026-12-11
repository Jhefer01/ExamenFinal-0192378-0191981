import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../models/transaction_model.dart';
import '../theme/app_theme.dart';
import '../utils/currency_helper.dart';
import '../widgets/donut_chart.dart';

class StatsScreen extends StatefulWidget {
  final int userId;

  const StatsScreen({super.key, required this.userId});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  String _selectedType = 'expense';
  bool _isLoading = true;
  FinancialSummary _summary = const FinancialSummary(
    totalIncome: 0,
    totalExpense: 0,
  );
  List<CategoryTotal> _categories = [];

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        DatabaseHelper.instance.getFinancialSummary(widget.userId),
        DatabaseHelper.instance.getCategoryTotals(
          userId: widget.userId,
          type: _selectedType,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as FinancialSummary;
        _categories = results[1] as List<CategoryTotal>;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _financialTip(double savingsRate) {
    if (_summary.totalIncome == 0) {
      return 'Registra tus ingresos para calcular tu capacidad de ahorro mensual.';
    }
    if (savingsRate >= 30) {
      return '¡Excelente salud financiera! Estás ahorrando más del 30% de tus ingresos en COP.';
    }
    if (savingsRate >= 15) {
      return 'Buen ritmo de ahorro. Destina una parte a tus metas en la pestaña Metas.';
    }
    if (savingsRate >= 0) {
      return 'Tus gastos están cerca de tus ingresos. Revisa tu categoría principal de gasto.';
    }
    return 'Alerta: tus gastos superan tus ingresos. Ajusta gastos no esenciales.';
  }

  @override
  Widget build(BuildContext context) {
    final totalSelected = _categories.fold<double>(0, (s, c) => s + c.total);
    final savingsRate = _summary.totalIncome > 0
        ? ((_summary.balance / _summary.totalIncome) * 100)
        : 0.0;

    final slices = _categories.map((cat) {
      final info = CategoryOption.find(cat.category, _selectedType);
      return DonutSlice(
        label: cat.category,
        value: cat.total,
        color: info.color,
      );
    }).toList();

    return RefreshIndicator(
      onRefresh: _loadStats,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
        children: [
          Text(
            'Estadísticas financieras',
            style: TextStyle(
              color: AppTheme.primaryText(context),
              fontSize: 22,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Análisis en tiempo real desde tu base SQLite (COP)',
            style: TextStyle(
              color: AppTheme.secondaryText(context),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 18),
          // Tarjeta de salud financiera
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: savingsRate >= 15
                    ? [const Color(0xFF065F46), const Color(0xFF10B981)]
                    : savingsRate >= 0
                        ? [const Color(0xFF1E3A8A), const Color(0xFF3B82F6)]
                        : [const Color(0xFF9F1239), const Color(0xFFF43F5E)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    savingsRate >= 15
                        ? Icons.trending_up_rounded
                        : savingsRate >= 0
                            ? Icons.insights_rounded
                            : Icons.warning_amber_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tasa de ahorro: ${savingsRate.toStringAsFixed(1)}%',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _financialTip(savingsRate),
                        style: const TextStyle(
                          color: Color(0xFFE2E8F0),
                          fontSize: 12.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Comparativo Ingresos vs Gastos
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Comparativo mensual (COP)',
                    style: TextStyle(
                      color: AppTheme.primaryText(context),
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _ComparisonBar(
                    label: 'Ingresos',
                    amount: _summary.totalIncome,
                    maxAmount: _summary.totalIncome > _summary.totalExpense
                        ? _summary.totalIncome
                        : _summary.totalExpense,
                    color: AppTheme.income,
                  ),
                  const SizedBox(height: 12),
                  _ComparisonBar(
                    label: 'Gastos',
                    amount: _summary.totalExpense,
                    maxAmount: _summary.totalIncome > _summary.totalExpense
                        ? _summary.totalIncome
                        : _summary.totalExpense,
                    color: AppTheme.expense,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          // Selector Gastos / Ingresos para el gráfico de dona
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: AppTheme.cardColor(context),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.borderColor(context)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _SegmentButton(
                    label: 'Gastos por categoría',
                    selected: _selectedType == 'expense',
                    activeColor: AppTheme.expense,
                    onTap: () {
                      if (_selectedType == 'expense') return;
                      setState(() => _selectedType = 'expense');
                      _loadStats();
                    },
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: _SegmentButton(
                    label: 'Ingresos por categoría',
                    selected: _selectedType == 'income',
                    activeColor: AppTheme.income,
                    onTap: () {
                      if (_selectedType == 'income') return;
                      setState(() => _selectedType = 'income');
                      _loadStats();
                    },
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
          else if (_categories.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    Icon(
                      Icons.pie_chart_outline_rounded,
                      size: 56,
                      color: AppTheme.secondaryText(context).withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Sin datos para graficar',
                      style: TextStyle(
                        color: AppTheme.primaryText(context),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Registra movimientos para ver tu distribución por categoría.',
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
          else ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    DonutChart(
                      slices: slices,
                      centerTitle: _selectedType == 'expense'
                          ? 'Total gastos'
                          : 'Total ingresos',
                    ),
                    const SizedBox(height: 20),
                    ..._categories.map((cat) {
                      final info = CategoryOption.find(
                        cat.category,
                        _selectedType,
                      );
                      final pct = totalSelected > 0
                          ? (cat.total / totalSelected)
                          : 0.0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: info.color.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    info.icon,
                                    color: info.color,
                                    size: 19,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        cat.category,
                                        style: TextStyle(
                                          color: AppTheme.primaryText(context),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      Text(
                                        '${cat.count} ${cat.count == 1 ? 'registro' : 'registros'} • ${(pct * 100).toStringAsFixed(1)}%',
                                        style: TextStyle(
                                          color: AppTheme.secondaryText(context),
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  CurrencyHelper.formatCOP(cat.total),
                                  style: TextStyle(
                                    color: AppTheme.primaryText(context),
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: pct,
                                minHeight: 7,
                                backgroundColor: AppTheme.borderColor(context),
                                valueColor: AlwaysStoppedAnimation(info.color),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ComparisonBar extends StatelessWidget {
  final String label;
  final double amount;
  final double maxAmount;
  final Color color;

  const _ComparisonBar({
    required this.label,
    required this.amount,
    required this.maxAmount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = maxAmount > 0 ? (amount / maxAmount).clamp(0.0, 1.0) : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                color: AppTheme.secondaryText(context),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              CurrencyHelper.formatCOP(amount, showCode: true),
              style: TextStyle(
                color: color,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 10,
            backgroundColor: AppTheme.borderColor(context),
            valueColor: AlwaysStoppedAnimation(color),
          ),
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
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
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
        decoration: BoxDecoration(
          color: selected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? Colors.white : AppTheme.secondaryText(context),
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}

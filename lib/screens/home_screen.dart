import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import '../main.dart';
import '../models/transaction_model.dart';
import '../models/user_model.dart';
import '../services/session_service.dart';
import '../theme/app_theme.dart';
import '../utils/currency_helper.dart';
import '../widgets/balance_card.dart';
import '../widgets/transaction_tile.dart';
import 'goals_screen.dart';
import 'login_screen.dart';
import 'stats_screen.dart';
import 'transaction_form_screen.dart';

class HomeScreen extends StatefulWidget {
  final UserModel user;

  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchController = TextEditingController();

  late UserModel _currentUser;
  int _selectedTab = 0;
  bool _hideAmounts = false;
  List<TransactionModel> _transactions = [];
  FinancialSummary _summary = const FinancialSummary(
    totalIncome: 0,
    totalExpense: 0,
  );
  String? _typeFilter; // null = Todos, 'income', 'expense'
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
    _loadData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final userId = _currentUser.id;
    if (userId == null) return;

    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        DatabaseHelper.instance.getTransactions(
          userId: userId,
          typeFilter: _typeFilter,
          searchQuery: _searchController.text,
        ),
        DatabaseHelper.instance.getFinancialSummary(userId),
      ]);

      if (!mounted) return;
      setState(() {
        _transactions = results[0] as List<TransactionModel>;
        _summary = results[1] as FinancialSummary;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _openCreateForm({String initialType = 'expense'}) async {
    final userId = _currentUser.id;
    if (userId == null) return;

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TransactionFormScreen(
          userId: userId,
          initialType: initialType,
        ),
      ),
    );

    if (saved == true) {
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Movimiento registrado en SQLite.'),
          backgroundColor: AppTheme.income,
        ),
      );
    }
  }

  Future<void> _openEditForm(TransactionModel transaction) async {
    final userId = _currentUser.id;
    if (userId == null) return;

    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TransactionFormScreen(
          userId: userId,
          existingTransaction: transaction,
        ),
      ),
    );

    if (updated == true) {
      await _loadData();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Movimiento actualizado correctamente.'),
          backgroundColor: AppTheme.primaryLight,
        ),
      );
    }
  }

  Future<void> _confirmAndDelete(TransactionModel transaction) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Eliminar movimiento'),
        content: Text(
          '¿Deseas eliminar "${transaction.title}" (${CurrencyHelper.formatCOP(transaction.amount)}) de tu base de datos local?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.expense),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirmed != true ||
        transaction.id == null ||
        _currentUser.id == null) {
      return;
    }

    await DatabaseHelper.instance.deleteTransaction(
      id: transaction.id!,
      userId: _currentUser.id!,
    );
    await _loadData();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Movimiento eliminado.'),
        backgroundColor: AppTheme.expense,
      ),
    );
  }

  Future<void> _toggleTheme() async {
    final isCurrentlyDark = themeModeNotifier.value == ThemeMode.dark;
    final nextDark = !isCurrentlyDark;
    themeModeNotifier.value = nextDark ? ThemeMode.dark : ThemeMode.light;
    await SessionService.saveDarkMode(nextDark);
  }

  Future<void> _showProfileSheet() async {
    final nameCtrl = TextEditingController(text: _currentUser.name);
    final updatedName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          22,
          20,
          22,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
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
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppTheme.primary,
                  child: Text(
                    _currentUser.initials,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentUser.name,
                        style: TextStyle(
                          color: AppTheme.primaryText(ctx),
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        _currentUser.email,
                        style: TextStyle(
                          color: AppTheme.secondaryText(ctx),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            TextField(
              controller: nameCtrl,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Editar nombre de perfil (UPDATE users)',
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () {
                final text = nameCtrl.text.trim();
                if (text.length >= 2) {
                  Navigator.of(ctx).pop(text);
                }
              },
              icon: const Icon(Icons.save_rounded),
              label: const Text('Actualizar nombre'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppTheme.expense,
                side: BorderSide(color: AppTheme.expense.withValues(alpha: 0.4)),
              ),
              onPressed: () {
                Navigator.of(ctx).pop();
                _handleLogout();
              },
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );

    nameCtrl.dispose();

    if (updatedName != null &&
        updatedName != _currentUser.name &&
        _currentUser.id != null) {
      await DatabaseHelper.instance.updateUserName(
        userId: _currentUser.id!,
        newName: updatedName,
      );
      if (!mounted) return;
      setState(() {
        _currentUser = UserModel(
          id: _currentUser.id,
          name: updatedName,
          email: _currentUser.email,
          passwordHash: _currentUser.passwordHash,
          createdAt: _currentUser.createdAt,
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Nombre de perfil actualizado en SQLite.'),
          backgroundColor: AppTheme.income,
        ),
      );
    }
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Cerrar sesión'),
        content: const Text('¿Seguro que deseas salir de tu cuenta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await SessionService.clearSession();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  Widget _buildDashboardTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header llamativo
                  Row(
                    children: [
                      GestureDetector(
                        onTap: _showProfileSheet,
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [AppTheme.primary, AppTheme.violet],
                            ),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            _currentUser.initials,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: GestureDetector(
                          onTap: _showProfileSheet,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${CurrencyHelper.greetingByHour()},',
                                style: TextStyle(
                                  color: AppTheme.secondaryText(context),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                _currentUser.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppTheme.primaryText(context),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: isDark ? 'Modo claro' : 'Modo oscuro',
                        onPressed: _toggleTheme,
                        icon: Icon(
                          isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: 'Perfil y sesión',
                        onPressed: _showProfileSheet,
                        icon: const Icon(Icons.manage_accounts_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  // Tarjeta premium en COP
                  BalanceCard(
                    summary: _summary,
                    transactionCount: _transactions.length,
                    hideAmounts: _hideAmounts,
                    onToggleHide: () {
                      setState(() => _hideAmounts = !_hideAmounts);
                    },
                  ),
                  const SizedBox(height: 18),
                  // Accesos rápidos
                  Row(
                    children: [
                      Expanded(
                        child: _QuickActionCard(
                          label: 'Ingreso',
                          icon: Icons.south_west_rounded,
                          color: AppTheme.income,
                          onTap: () => _openCreateForm(initialType: 'income'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickActionCard(
                          label: 'Gasto',
                          icon: Icons.north_east_rounded,
                          color: AppTheme.expense,
                          onTap: () => _openCreateForm(initialType: 'expense'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickActionCard(
                          label: 'Gráficos',
                          icon: Icons.pie_chart_rounded,
                          color: AppTheme.accent,
                          onTap: () => setState(() => _selectedTab = 1),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _QuickActionCard(
                          label: 'Metas',
                          icon: Icons.flag_rounded,
                          color: AppTheme.violet,
                          onTap: () => setState(() => _selectedTab = 2),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Buscador
                  TextField(
                    controller: _searchController,
                    onChanged: (_) => _loadData(),
                    decoration: InputDecoration(
                      hintText: 'Buscar por título, categoría o nota...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                _loadData();
                              },
                              icon: const Icon(Icons.close_rounded),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 14),
                  // Filtros por tipo
                  Row(
                    children: [
                      _FilterChipButton(
                        label: 'Todos',
                        selected: _typeFilter == null,
                        onTap: () {
                          setState(() => _typeFilter = null);
                          _loadData();
                        },
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: 'Ingresos',
                        selected: _typeFilter == 'income',
                        activeColor: AppTheme.income,
                        onTap: () {
                          setState(() => _typeFilter = 'income');
                          _loadData();
                        },
                      ),
                      const SizedBox(width: 8),
                      _FilterChipButton(
                        label: 'Gastos',
                        selected: _typeFilter == 'expense',
                        activeColor: AppTheme.expense,
                        onTap: () {
                          setState(() => _typeFilter = 'expense');
                          _loadData();
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Movimientos recientes',
                        style: TextStyle(
                          color: AppTheme.primaryText(context),
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${_transactions.length} registros',
                        style: TextStyle(
                          color: AppTheme.secondaryText(context),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading)
            const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_transactions.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.receipt_long_rounded,
                      size: 64,
                      color: AppTheme.secondaryText(context)
                          .withValues(alpha: 0.45),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No hay movimientos registrados',
                      style: TextStyle(
                        color: AppTheme.primaryText(context),
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Usa "+ Ingreso", "- Gasto" o el botón flotante para insertar un registro.',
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
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final tx = _transactions[index];
                    return Dismissible(
                      key: ValueKey('tx_${tx.id}'),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (_) async {
                        await _confirmAndDelete(tx);
                        return false;
                      },
                      background: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.only(right: 22),
                        alignment: Alignment.centerRight,
                        decoration: BoxDecoration(
                          color: AppTheme.expense,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(
                          Icons.delete_outline_rounded,
                          color: Colors.white,
                          size: 28,
                        ),
                      ),
                      child: TransactionTile(
                        transaction: tx,
                        hideAmounts: _hideAmounts,
                        onEdit: () => _openEditForm(tx),
                        onDelete: () => _confirmAndDelete(tx),
                      ),
                    );
                  },
                  childCount: _transactions.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final userId = _currentUser.id ?? 0;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: switch (_selectedTab) {
              0 => _buildDashboardTab(),
              1 => StatsScreen(key: ValueKey('stats_${_transactions.length}'), userId: userId),
              _ => GoalsScreen(userId: userId),
            },
          ),
        ),
      ),
      floatingActionButton: _selectedTab == 0
          ? FloatingActionButton.extended(
              onPressed: () => _openCreateForm(),
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Nuevo',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (index) {
          setState(() => _selectedTab = index);
          if (index == 0) _loadData();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: Icon(Icons.pie_chart_rounded),
            label: 'Estadísticas',
          ),
          NavigationDestination(
            icon: Icon(Icons.flag_outlined),
            selectedIcon: Icon(Icons.flag_rounded),
            label: 'Metas',
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.cardColor(context),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderColor(context)),
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppTheme.primaryText(context),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeColor;
  final VoidCallback onTap;

  const _FilterChipButton({
    required this.label,
    required this.selected,
    this.activeColor = AppTheme.primary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? activeColor : AppTheme.cardColor(context),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? activeColor : AppTheme.borderColor(context),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppTheme.secondaryText(context),
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

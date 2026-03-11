import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import 'add_transaction_screen.dart';
import 'add_production_screen.dart';

class UnitScreen extends StatefulWidget {
  final UnitType unit;
  const UnitScreen({super.key, required this.unit});

  @override
  State<UnitScreen> createState() => _UnitScreenState();
}

class _UnitScreenState extends State<UnitScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(
      length: widget.unit.hasProduction ? 3 : 2,
      vsync: this,
    );
    // Load real data from Supabase
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().loadUnit(widget.unit);
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.unit.color;
    final hasProd = widget.unit.hasProduction;
    final provider = context.read<AppProvider>();
    final isDirectUnit = !provider.currentUser!.role.isAdmin;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: color,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: !isDirectUnit,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.unit.displayName,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text(widget.unit.description,
                style: const TextStyle(fontSize: 11, color: Colors.white70)),
          ],
        ),
        actions: [
          if (isDirectUnit)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Logout',
              onPressed: () => provider.logout(),
            ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: Colors.white,
          indicatorWeight: 3,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: [
            const Tab(text: 'Stock'),
            const Tab(text: 'Transactions'),
            if (hasProd) const Tab(text: 'Production'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _StockTab(unit: widget.unit),
          _TransactionsTab(unit: widget.unit),
          if (hasProd) _ProductionTab(unit: widget.unit),
        ],
      ),
      floatingActionButton: _buildFab(context, hasProd),
    );
  }

  Widget _buildFab(BuildContext context, bool hasProd) {
    final color = widget.unit.color;
    if (!hasProd) {
      return FloatingActionButton.extended(
        backgroundColor: color,
        foregroundColor: Colors.white,
        onPressed: () => _openAddTransaction(context),
        icon: const Icon(Icons.add),
        label: const Text('Add Entry'),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        FloatingActionButton.small(
          heroTag: 'fab_tx',
          backgroundColor: color.withValues(alpha: 0.85),
          foregroundColor: Colors.white,
          onPressed: () => _openAddTransaction(context),
          tooltip: 'Add Transaction',
          child: const Icon(Icons.swap_horiz),
        ),
        const SizedBox(height: 10),
        FloatingActionButton.extended(
          heroTag: 'fab_prod',
          backgroundColor: color,
          foregroundColor: Colors.white,
          onPressed: () => _openAddProduction(context),
          icon: const Icon(Icons.precision_manufacturing_outlined),
          label: const Text('Add Production'),
        ),
      ],
    );
  }

  void _openAddTransaction(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddTransactionScreen(unit: widget.unit),
      ),
    );
  }

  void _openAddProduction(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddProductionScreen(unit: widget.unit),
      ),
    );
  }
}

// ── Stock Tab ────────────────────────────────────────────────────────────────

class _StockTab extends StatelessWidget {
  final UnitType unit;
  const _StockTab({required this.unit});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final stocks = provider.getStock(unit);

        if (stocks.isEmpty) {
          return _emptyState(
              Icons.inventory_2_outlined, 'No stock recorded yet');
        }

        final lowStock = provider.getLowStockItems(unit);
        return Column(
          children: [
            _StockSummaryRow(unit: unit, provider: provider),
            if (lowStock.isNotEmpty)
              Container(
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  border: Border.all(color: Colors.orange[300]!),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: Colors.orange[700], size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${lowStock.length} item${lowStock.length == 1 ? '' : 's'} '
                        'below 100 — consider restocking.',
                        style: TextStyle(
                            fontSize: 12, color: Colors.orange[800]),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: stocks.length,
                separatorBuilder: (context, index) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _StockTile(stock: stocks[i], unit: unit),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _StockSummaryRow extends StatelessWidget {
  final UnitType unit;
  final AppProvider provider;
  const _StockSummaryRow({required this.unit, required this.provider});

  @override
  Widget build(BuildContext context) {
    final inward = provider.getTotalInward(unit);
    final outward = provider.getTotalOutward(unit);

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _StatCell(
                label: 'Total Production',
                value: _fmt(inward),
                icon: Icons.arrow_downward_rounded,
                color: Colors.green[700]!)),
          Container(width: 1, height: 36, color: Colors.grey[200]),
          Expanded(
            child: _StatCell(
                label: 'Total Despatch',
                value: _fmt(outward),
                icon: Icons.arrow_upward_rounded,
                color: Colors.red[700]!)),
          Container(width: 1, height: 36, color: Colors.grey[200]),
          Expanded(
            child: _StatCell(
                label: 'Materials',
                value: '${provider.getStock(unit).length}',
                icon: Icons.layers_outlined,
                color: unit.color)),
        ],
      ),
    );
  }

  String _fmt(double v) => v >= 1000
      ? '${(v / 1000).toStringAsFixed(1)}t'
      : '${v.toStringAsFixed(0)}kg';
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCell(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 3),
            Text(value,
                style: TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 16, color: color)),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
      ],
    );
  }
}

class _StockTile extends StatelessWidget {
  final MaterialStock stock;
  final UnitType unit;
  const _StockTile({required this.stock, required this.unit});

  @override
  Widget build(BuildContext context) {
    final isLow = stock.quantity < 100;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: isLow
            ? Border.all(color: Colors.orange[300]!, width: 1.5)
            : null,
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 2))
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: unit.color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(unit.icon, color: unit.color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stock.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (isLow)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(Icons.warning_amber_rounded,
                            color: Colors.orange, size: 13),
                      ),
                    Text(
                      isLow ? 'Low stock' : 'In stock',
                      style: TextStyle(
                        fontSize: 11,
                        color: isLow ? Colors.orange[700] : Colors.green[700],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                stock.quantity.toStringAsFixed(
                    stock.unit == 'pcs' ? 0 : 1),
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 18),
              ),
              Text(stock.unit,
                  style: TextStyle(fontSize: 11, color: Colors.grey[500])),
            ],
          )
        ],
      ),
    );
  }
}

// ── Transactions Tab ─────────────────────────────────────────────────────────

class _TransactionsTab extends StatefulWidget {
  final UnitType unit;
  const _TransactionsTab({required this.unit});

  @override
  State<_TransactionsTab> createState() => _TransactionsTabState();
}

class _TransactionsTabState extends State<_TransactionsTab> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  TransactionType? _typeFilter; // null = all
  DateTimeRange? _dateRange;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<InventoryTransaction> _apply(List<InventoryTransaction> all) {
    var list = all;
    if (_typeFilter != null) {
      list = list.where((t) => t.type == _typeFilter).toList();
    }
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      list = list
          .where((t) =>
              t.materialName.toLowerCase().contains(q) ||
              (t.externalParty?.toLowerCase().contains(q) ?? false) ||
              (t.counterpartUnit?.displayName.toLowerCase().contains(q) ??
                  false))
          .toList();
    }
    if (_dateRange != null) {
      list = list
          .where((t) =>
              !t.date.isBefore(_dateRange!.start) &&
              !t.date.isAfter(_dateRange!.end))
          .toList();
    }
    return list;
  }

  Future<void> _pickDateRange(BuildContext context) async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _dateRange,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme:
              ColorScheme.light(primary: widget.unit.color),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dateRange = picked);
  }

  Future<void> _exportCsv(
      BuildContext context, List<InventoryTransaction> txs) async {
    if (txs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No transactions to export')),
      );
      return;
    }

    final buf = StringBuffer();
    buf.writeln(
        'Date,Type,Material,Quantity,Unit,Source/Destination,Notes');
    for (final t in txs) {
      final date = DateFormat('dd/MM/yyyy').format(t.date);
      final type =
          t.type == TransactionType.inward ? 'Inword' : 'Outword';
      final party = t.counterpartUnit?.displayName ??
          t.externalParty ??
          '';
      final notes = (t.notes ?? '').replaceAll(',', ';');
      final material = t.materialName.replaceAll(',', ';');
      buf.writeln('$date,$type,$material,${t.quantity},${t.materialUnit},$party,$notes');
    }

    final dir = await getTemporaryDirectory();
    final unitName =
        widget.unit.displayName.replaceAll(' ', '_').toLowerCase();
    final fileName =
        '${unitName}_transactions_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv';
    final file = File('${dir.path}/$fileName');
    await file.writeAsString(buf.toString());

    if (!context.mounted) return;
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'text/csv')],
      subject: '${widget.unit.displayName} Transactions',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final allTxs = provider.getTransactions(widget.unit);
        final filtered = _apply(allTxs);
        final color = widget.unit.color;
        final hasFilter =
            _typeFilter != null || _dateRange != null || _query.isNotEmpty;

        return Column(
          children: [
            // ── Search bar ───────────────────────────────────────────────
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (v) => setState(() => _query = v.trim()),
                decoration: InputDecoration(
                  hintText: 'Search material, party…',
                  hintStyle:
                      TextStyle(fontSize: 13, color: Colors.grey[400]),
                  prefixIcon:
                      Icon(Icons.search, size: 20, color: Colors.grey[400]),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                      vertical: 10, horizontal: 12),
                  border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey[300]!)),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey[300]!)),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: color, width: 1.5)),
                ),
              ),
            ),

            // ── Filter chips ─────────────────────────────────────────────
            Container(
              color: Colors.white,
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  _FilterChip(
                    label: 'All',
                    selected: _typeFilter == null,
                    color: color,
                    onTap: () => setState(() => _typeFilter = null),
                  ),
                  const SizedBox(width: 6),
                  _FilterChip(
                    label: 'Inword',
                    selected: _typeFilter == TransactionType.inward,
                    color: Colors.green[700]!,
                    onTap: () => setState(() => _typeFilter =
                        _typeFilter == TransactionType.inward
                            ? null
                            : TransactionType.inward),
                  ),
                  const SizedBox(width: 6),
                  _FilterChip(
                    label: 'Outword',
                    selected: _typeFilter == TransactionType.outward,
                    color: Colors.red[700]!,
                    onTap: () => setState(() => _typeFilter =
                        _typeFilter == TransactionType.outward
                            ? null
                            : TransactionType.outward),
                  ),
                  const Spacer(),
                  // Date range button
                  GestureDetector(
                    onTap: () => _pickDateRange(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: _dateRange != null
                            ? color.withValues(alpha: 0.12)
                            : Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                            color: _dateRange != null
                                ? color
                                : Colors.grey[300]!),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.date_range,
                              size: 14,
                              color: _dateRange != null
                                  ? color
                                  : Colors.grey[500]),
                          const SizedBox(width: 4),
                          Text(
                            _dateRange == null
                                ? 'Date'
                                : '${DateFormat('dd MMM').format(_dateRange!.start)}–${DateFormat('dd MMM').format(_dateRange!.end)}',
                            style: TextStyle(
                                fontSize: 11,
                                color: _dateRange != null
                                    ? color
                                    : Colors.grey[600],
                                fontWeight: _dateRange != null
                                    ? FontWeight.w600
                                    : FontWeight.normal),
                          ),
                          if (_dateRange != null) ...[
                            const SizedBox(width: 4),
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _dateRange = null),
                              child: Icon(Icons.close,
                                  size: 12, color: color),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Export button
                  GestureDetector(
                    onTap: () => _exportCsv(context, filtered),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.download_outlined,
                              size: 14, color: Colors.grey[600]),
                          const SizedBox(width: 4),
                          Text('CSV',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey[600])),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Result count ─────────────────────────────────────────────
            if (hasFilter)
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  '${filtered.length} of ${allTxs.length} transactions',
                  style:
                      TextStyle(fontSize: 11, color: Colors.grey[500]),
                ),
              ),

            const Divider(height: 1),

            // ── List ─────────────────────────────────────────────────────
            Expanded(
              child: filtered.isEmpty
                  ? _emptyState(
                      Icons.search_off_rounded,
                      hasFilter ? 'No matches' : 'No transactions yet')
                  : ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: 8),
                      itemBuilder: (_, i) =>
                          _TxTile(tx: filtered[i], unit: widget.unit),
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _FilterChip(
      {required this.label,
      required this.selected,
      required this.color,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.12) : Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
          border:
              Border.all(color: selected ? color : Colors.grey[300]!),
        ),
        child: Text(
          label,
          style: TextStyle(
              fontSize: 12,
              color: selected ? color : Colors.grey[600],
              fontWeight:
                  selected ? FontWeight.w600 : FontWeight.normal),
        ),
      ),
    );
  }
}

class _TxTile extends StatelessWidget {
  final InventoryTransaction tx;
  final UnitType unit;
  const _TxTile({required this.tx, required this.unit});

  @override
  Widget build(BuildContext context) {
    final isInward = tx.type == TransactionType.inward;
    final color = isInward ? Colors.green[700]! : Colors.red[700]!;
    final icon = isInward ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded;

    String counterpartLabel = '';
    if (tx.counterpartUnit != null) {
      counterpartLabel =
          '${isInward ? 'From' : 'To'}: ${tx.counterpartUnit!.shortName}';
    } else if (tx.externalParty != null) {
      counterpartLabel =
          '${isInward ? 'From' : 'To'}: ${tx.externalParty}';
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 2))
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tx.materialName,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (counterpartLabel.isNotEmpty) ...[
                      Icon(Icons.link, size: 11, color: Colors.grey[500]),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(counterpartLabel,
                            style: TextStyle(
                                fontSize: 11, color: Colors.grey[600]),
                            overflow: TextOverflow.ellipsis),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Icon(Icons.calendar_today_outlined,
                        size: 11, color: Colors.grey[500]),
                    const SizedBox(width: 3),
                    Text(
                      DateFormat('dd MMM yyyy').format(tx.date),
                      style:
                          TextStyle(fontSize: 11, color: Colors.grey[600]),
                    ),
                  ],
                ),
                if (tx.notes != null && tx.notes!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(tx.notes!,
                        style:
                            TextStyle(fontSize: 11, color: Colors.grey[500])),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${isInward ? '+' : '-'}${tx.quantity.toStringAsFixed(tx.materialUnit == 'pcs' ? 0 : 1)} ${tx.materialUnit}',
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 13),
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, size: 16, color: Colors.grey[400]),
                padding: EdgeInsets.zero,
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(children: [
                      const Icon(Icons.edit_outlined, size: 16),
                      const SizedBox(width: 8),
                      const Text('Edit'),
                    ]),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(children: [
                      Icon(Icons.delete_outline,
                          size: 16, color: Colors.red[700]),
                      const SizedBox(width: 8),
                      Text('Delete',
                          style: TextStyle(color: Colors.red[700])),
                    ]),
                  ),
                ],
                onSelected: (v) async {
                  if (v == 'edit') {
                    if (!context.mounted) return;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => AddTransactionScreen(
                            unit: unit, existing: tx),
                      ),
                    );
                  } else if (v == 'delete') {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Delete Transaction?'),
                        content: Text(
                            'Remove “${tx.materialName}” '
                            '(${tx.quantity.toStringAsFixed(1)} ${tx.materialUnit}) '
                            'from records? This will reverse the stock change.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel')),
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text('Delete',
                                  style:
                                      TextStyle(color: Colors.red[700]))),
                        ],
                      ),
                    );
                    if (ok == true && context.mounted) {
                      await context
                          .read<AppProvider>()
                          .deleteTransaction(tx.id, unit);
                    }
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Production Tab ───────────────────────────────────────────────────────────

class _ProductionTab extends StatelessWidget {
  final UnitType unit;
  const _ProductionTab({required this.unit});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final entries = provider.getProductions(unit);
        if (entries.isEmpty) {
          return _emptyState(
              Icons.precision_manufacturing_outlined, 'No production batches yet');
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: entries.length,
          separatorBuilder: (context, index) => const SizedBox(height: 10),
          itemBuilder: (_, i) => _ProdTile(entry: entries[i]),
        );
      },
    );
  }
}

class _ProdTile extends StatelessWidget {
  final ProductionEntry entry;
  const _ProdTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final color = entry.unitType.color;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(entry.productType,
                    style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 14)),
              ),
              const Spacer(),
              Text(
                DateFormat('dd MMM yyyy').format(entry.date),
                style: TextStyle(fontSize: 11, color: Colors.grey[500]),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, size: 16, color: Colors.grey[400]),
                padding: EdgeInsets.zero,
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(children: [
                      Icon(Icons.delete_outline,
                          size: 16, color: Colors.red[700]),
                      const SizedBox(width: 8),
                      Text('Delete',
                          style: TextStyle(color: Colors.red[700])),
                    ]),
                  ),
                ],
                onSelected: (v) async {
                  if (v == 'delete') {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Delete Production Entry?'),
                        content: Text(
                            'Remove “${entry.productType}” batch '
                            '(${entry.totalProduced} ${entry.productUnit}) '
                            'from records? This will reverse all stock changes.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel')),
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: Text('Delete',
                                  style:
                                      TextStyle(color: Colors.red[700]))),
                        ],
                      ),
                    );
                    if (ok == true && context.mounted) {
                      await context
                          .read<AppProvider>()
                          .deleteProductionEntry(
                              entry.id, entry.unitType);
                    }
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _ProdStat(
                  label: 'Produced',
                  value: '${entry.totalProduced}',
                  unit: entry.productUnit,
                  color: color),
              if (entry.unitType.tracksDamaged) ...[
                const SizedBox(width: 16),
                _ProdStat(
                    label: 'Damaged',
                    value: '${entry.damaged}',
                    unit: entry.productUnit,
                    color: Colors.orange[700]!),
                const SizedBox(width: 16),
                _ProdStat(
                    label: 'Good',
                    value: '${entry.goodPieces}',
                    unit: entry.productUnit,
                    color: Colors.green[700]!),
              ],
            ],
          ),
          if (entry.materialsUsed.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Text('Materials Used',
                style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: entry.materialsUsed
                  .map((m) => _MatChip(usage: m))
                  .toList(),
            ),
          ],
          if (entry.notes != null && entry.notes!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(entry.notes!,
                style: TextStyle(fontSize: 12, color: Colors.grey[500])),
          ]
        ],
      ),
    );
  }
}

class _ProdStat extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final Color color;
  const _ProdStat(
      {required this.label,
      required this.value,
      required this.unit,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                  text: value,
                  style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 20,
                      fontFamily:
                          DefaultTextStyle.of(context).style.fontFamily)),
              TextSpan(
                  text: ' $unit',
                  style: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 11,
                      fontFamily:
                          DefaultTextStyle.of(context).style.fontFamily)),
            ],
          ),
        ),
        Text(label,
            style: TextStyle(fontSize: 10, color: Colors.grey[500])),
      ],
    );
  }
}

class _MatChip extends StatelessWidget {
  final MaterialUsage usage;
  const _MatChip({required this.usage});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Text(
        '${usage.materialName}: ${usage.quantity.toStringAsFixed(1)} ${usage.materialUnit}',
        style: const TextStyle(fontSize: 11),
      ),
    );
  }
}

// ── Helpers ──────────────────────────────────────────────────────────────────

Widget _emptyState(IconData icon, String msg) {
  return Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 56, color: Colors.grey[300]),
        const SizedBox(height: 12),
        Text(msg,
            style: TextStyle(color: Colors.grey[500], fontSize: 15)),
      ],
    ),
  );
}

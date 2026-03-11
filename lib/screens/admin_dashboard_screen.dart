import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import 'unit_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AppProvider>().loadAllUnits();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D47A1),
        foregroundColor: Colors.white,
        title: const Text(
          'Admin Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh all units',
            onPressed: () => context.read<AppProvider>().loadAllUnits(),
          ),
        ],
      ),
      body: Consumer<AppProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final allUnits = UnitType.values;
          final totalTx = allUnits.fold<int>(
              0, (s, u) => s + provider.getTransactionCount(u));
          final totalProd = allUnits.fold<int>(
              0, (s, u) => s + provider.getProductionCount(u));
          final lowStockItems = [
            for (final u in allUnits)
              for (final s in provider.getLowStockItems(u)) (unit: u, stock: s),
          ];

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // ── Stat cards ───────────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Units',
                      value: '${allUnits.length}',
                      icon: Icons.grid_view_rounded,
                      color: const Color(0xFF0D47A1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: 'Transactions',
                      value: '$totalTx',
                      icon: Icons.swap_horiz,
                      color: Colors.teal[700]!,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: 'Batches',
                      value: '$totalProd',
                      icon: Icons.precision_manufacturing_outlined,
                      color: Colors.purple[700]!,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _StatCard(
                      label: 'Low Stock',
                      value: '${lowStockItems.length}',
                      icon: Icons.warning_amber_rounded,
                      color: lowStockItems.isEmpty
                          ? Colors.green[700]!
                          : Colors.orange[700]!,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // ── Low stock alerts ─────────────────────────────────────────
              if (lowStockItems.isNotEmpty) ...[
                _SectionHeader(
                  title: 'Low Stock Alerts',
                  icon: Icons.warning_amber_rounded,
                  color: Colors.orange[700]!,
                  trailing: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.orange[100],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${lowStockItems.length} item${lowStockItems.length == 1 ? '' : 's'}',
                      style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange[800],
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                ...lowStockItems.map((item) =>
                    _LowStockAlertTile(unit: item.unit, stock: item.stock)),
                const SizedBox(height: 20),
              ],

              // ── All units ────────────────────────────────────────────────
              const _SectionHeader(
                title: 'All Units',
                icon: Icons.grid_view_rounded,
                color: Color(0xFF0D47A1),
              ),
              const SizedBox(height: 8),
              ...allUnits.map(
                (unit) => _UnitSummaryCard(
                  unit: unit,
                  provider: provider,
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => UnitScreen(unit: unit)),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}

// ── Stat card ────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2))
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 20, color: color)),
          const SizedBox(height: 2),
          Text(label,
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

// ── Section header ────────────────────────────────────────────────────────────

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final Widget? trailing;
  const _SectionHeader({
    required this.title,
    required this.icon,
    required this.color,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Text(title,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Colors.grey[800])),
        if (trailing != null) ...[const Spacer(), trailing!],
      ],
    );
  }
}

// ── Low stock alert tile ──────────────────────────────────────────────────────

class _LowStockAlertTile extends StatelessWidget {
  final UnitType unit;
  final MaterialStock stock;
  const _LowStockAlertTile({required this.unit, required this.stock});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange[200]!),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 3,
              offset: const Offset(0, 1))
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.warning_amber_rounded,
                color: Colors.orange[700], size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stock.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                const SizedBox(height: 3),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: unit.color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(unit.shortName,
                      style: TextStyle(
                          fontSize: 10,
                          color: unit.color,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                stock.quantity
                    .toStringAsFixed(stock.unit == 'pcs' ? 0 : 1),
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.orange[700]),
              ),
              Text(stock.unit,
                  style: TextStyle(fontSize: 11, color: Colors.grey[500])),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Unit summary card ────────────────────────────────────────────────────────

class _UnitSummaryCard extends StatelessWidget {
  final UnitType unit;
  final AppProvider provider;
  final VoidCallback onTap;
  const _UnitSummaryCard({
    required this.unit,
    required this.provider,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = unit.color;
    final txCount = provider.getTransactionCount(unit);
    final prodCount = provider.getProductionCount(unit);
    final stockCount = provider.getStock(unit).length;
    final lowCount = provider.getLowStockItems(unit).length;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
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
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(unit.icon, color: color, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(unit.displayName,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15)),
                      if (lowCount > 0) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: Colors.orange[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.warning_amber_rounded,
                                  size: 10, color: Colors.orange[700]),
                              const SizedBox(width: 2),
                              Text('$lowCount low',
                                  style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.orange[700],
                                      fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      _MiniStat(
                          icon: Icons.layers_outlined,
                          label: '$stockCount materials',
                          color: color),
                      const SizedBox(width: 12),
                      _MiniStat(
                          icon: Icons.swap_horiz,
                          label: '$txCount tx',
                          color: Colors.teal[600]!),
                      if (unit.hasProduction) ...[
                        const SizedBox(width: 12),
                        _MiniStat(
                            icon: Icons.precision_manufacturing_outlined,
                            label: '$prodCount batches',
                            color: Colors.purple[600]!),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: Colors.grey[400], size: 20),
          ],
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _MiniStat(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 3),
        Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
      ],
    );
  }
}

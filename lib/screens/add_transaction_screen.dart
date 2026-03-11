import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import 'form_helpers.dart';

class AddTransactionScreen extends StatefulWidget {
  final UnitType unit;
  final InventoryTransaction? existing;
  const AddTransactionScreen({super.key, required this.unit, this.existing});

  @override
  State<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends State<AddTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _materialCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _partyCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  TransactionType _type = TransactionType.inward;
  UnitType? _counterpart;
  String _unit = 'kg';
  DateTime _date = DateTime.now();

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      final e = widget.existing!;
      _type = e.type;
      _counterpart = e.counterpartUnit;
      _unit = e.materialUnit;
      _date = e.date;
      _materialCtrl.text = e.materialName;
      _qtyCtrl.text =
          e.quantity.toStringAsFixed(e.materialUnit == 'pcs' ? 0 : 1);
      _partyCtrl.text = e.externalParty ?? '';
      _notesCtrl.text = e.notes ?? '';
    }
  }

  @override
  void dispose() {
    _materialCtrl.dispose();
    _qtyCtrl.dispose();
    _partyCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  List<UnitType> get _counterpartOptions => _type == TransactionType.inward
      ? widget.unit.validSources
      : widget.unit.validDestinations;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final tx = InventoryTransaction(
      id: widget.existing?.id ?? 'tx_${DateTime.now().millisecondsSinceEpoch}',
      date: _date,
      unitType: widget.unit,
      type: _type,
      materialName: _materialCtrl.text.trim(),
      quantity: double.parse(_qtyCtrl.text.trim()),
      materialUnit: _unit,
      counterpartUnit: _counterpart,
      externalParty:
          _partyCtrl.text.trim().isEmpty ? null : _partyCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    final provider = context.read<AppProvider>();
    if (widget.existing != null) {
      await provider.updateTransaction(widget.existing!, tx);
    } else {
      await provider.addTransaction(tx);
    }
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.existing != null
            ? 'Transaction updated'
            : 'Transaction recorded'),
        backgroundColor: widget.unit.color,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.unit.color;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        backgroundColor: color,
        foregroundColor: Colors.white,
        title: Text(
          widget.existing != null
              ? 'Edit Transaction — ${widget.unit.shortName}'
              : 'Add Transaction — ${widget.unit.shortName}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Transaction type toggle ────────────────────────────────────
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FormLabel('Transaction Type'),
                  const SizedBox(height: 8),
                  Row(
                    children: TransactionType.values.map((t) {
                      final selected = _type == t;
                      final tColor =
                          t == TransactionType.inward ? Colors.green[700]! : Colors.red[700]!;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(
                              right: t == TransactionType.inward ? 6 : 0),
                          child: GestureDetector(
                            onTap: () => setState(() {
                              _type = t;
                              _counterpart = null;
                            }),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: selected
                                    ? tColor.withValues(alpha: 0.12)
                                    : Colors.grey[100],
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: selected ? tColor : Colors.grey[300]!,
                                    width: selected ? 2 : 1),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    t == TransactionType.inward
                                        ? Icons.arrow_downward_rounded
                                        : Icons.arrow_upward_rounded,
                                    color: selected ? tColor : Colors.grey,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    t == TransactionType.inward
                                        ? 'Inword'
                                        : 'Outword',
                                    style: TextStyle(
                                      color: selected ? tColor : Colors.grey[700],
                                      fontWeight: selected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Material details ───────────────────────────────────────────
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FormLabel('Material Details'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _materialCtrl,
                    decoration: inputDeco(
                        'Material Name', 'e.g., HDPE, Compound A, 200L Drum'),
                    textCapitalization: TextCapitalization.words,
                    validator: (v) =>
                        v == null || v.trim().isEmpty ? 'Required' : null,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: TextFormField(
                          controller: _qtyCtrl,
                          decoration: inputDeco('Quantity', '0.0'),
                          keyboardType: const TextInputType.numberWithOptions(
                              decimal: true),
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d*'))
                          ],
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Required';
                            final n = double.tryParse(v.trim());
                            if (n == null || n <= 0) return 'Must be > 0';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          initialValue: _unit,
                          decoration: inputDeco('Unit', ''),
                          items: const ['kg', 'g', 'ton', 'L', 'pcs', 'bags']
                              .map((u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(u),
                                  ))
                              .toList(),
                          onChanged: (v) => setState(() => _unit = v!),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Counterpart ────────────────────────────────────────────────
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FormLabel(_type == TransactionType.inward ? 'Source' : 'Destination'),
                  const SizedBox(height: 12),
                  if (_counterpartOptions.isNotEmpty)
                    DropdownButtonFormField<UnitType?>(
                      initialValue: _counterpart,
                      decoration: inputDeco('Internal Unit (optional)', '—'),
                      items: [
                        const DropdownMenuItem(
                            value: null, child: Text('— External party —')),
                        ..._counterpartOptions.map(
                          (u) => DropdownMenuItem(
                            value: u,
                            child: Text(u.displayName),
                          ),
                        ),
                      ],
                      onChanged: (v) => setState(() => _counterpart = v),
                    ),
                  if (_counterpart == null) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _partyCtrl,
                      decoration: inputDeco(
                          'External Party Name',
                          _type == TransactionType.inward
                              ? 'e.g., ONGC Polymers Ltd'
                              : 'e.g., Ahmad Brothers'),
                      textCapitalization: TextCapitalization.words,
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Date & notes ───────────────────────────────────────────────
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FormLabel('Date & Notes'),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _date,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) setState(() => _date = picked);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 14),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[400]!),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.calendar_today_outlined,
                              size: 18, color: Colors.grey[600]),
                          const SizedBox(width: 10),
                          Text(
                            '${_date.day}/${_date.month}/${_date.year}',
                            style: const TextStyle(fontSize: 15),
                          ),
                          const Spacer(),
                          Text('Tap to change',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.grey[400])),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _notesCtrl,
                    decoration: inputDeco(
                        'Notes (optional)', 'Any additional remarks…'),
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: color,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _save,
                icon: const Icon(Icons.check_rounded),
                label: Text(
                  widget.existing != null
                      ? 'Update Transaction'
                      : 'Save Transaction',
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}


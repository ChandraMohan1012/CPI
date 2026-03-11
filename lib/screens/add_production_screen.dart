import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/app_provider.dart';
import 'form_helpers.dart';

class AddProductionScreen extends StatefulWidget {
  final UnitType unit;
  const AddProductionScreen({super.key, required this.unit});

  @override
  State<AddProductionScreen> createState() => _AddProductionScreenState();
}

class _AddProductionScreenState extends State<AddProductionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _productCtrl = TextEditingController();
  final _totalCtrl = TextEditingController();
  final _damagedCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _productUnit = 'pcs';
  DateTime _date = DateTime.now();

  final List<_MaterialRow> _matRows = [];

  @override
  void dispose() {
    _productCtrl.dispose();
    _totalCtrl.dispose();
    _damagedCtrl.dispose();
    _notesCtrl.dispose();
    for (final r in _matRows) {
      r.dispose();
    }
    super.dispose();
  }

  void _addMaterialRow() {
    setState(() => _matRows.add(_MaterialRow()));
  }

  void _removeMaterialRow(int index) {
    _matRows[index].dispose();
    setState(() => _matRows.removeAt(index));
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final materialsUsed = _matRows
        .where((r) => r.nameCtrl.text.trim().isNotEmpty)
        .map((r) => MaterialUsage(
              materialName: r.nameCtrl.text.trim(),
              quantity: double.tryParse(r.qtyCtrl.text.trim()) ?? 0,
              materialUnit: r.unit,
            ))
        .toList();

    final total = int.tryParse(_totalCtrl.text.trim()) ?? 0;
    final damaged = widget.unit.tracksDamaged
        ? (int.tryParse(_damagedCtrl.text.trim()) ?? 0)
        : 0;

    final entry = ProductionEntry(
      id: 'prod_${DateTime.now().millisecondsSinceEpoch}',
      date: _date,
      unitType: widget.unit,
      productType: _productCtrl.text.trim(),
      materialsUsed: materialsUsed,
      totalProduced: total,
      damaged: damaged,
      productUnit: _productUnit,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    await context.read<AppProvider>().addProductionEntry(entry);
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Production batch recorded'),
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
          'Add Production — ${widget.unit.shortName}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Product info ───────────────────────────────────────────────
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const FormLabel('Product'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _productCtrl,
                    decoration: inputDeco(
                      'Product Type',
                      _productHint,
                    ),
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
                          controller: _totalCtrl,
                          decoration: inputDeco('Qty Produced', '0'),
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                          validator: (v) {
                            if (v == null || v.trim().isEmpty) return 'Required';
                            final n = int.tryParse(v.trim());
                            if (n == null || n <= 0) return 'Must be > 0';
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<String>(
                          initialValue: _productUnit,
                          decoration: inputDeco('Unit', ''),
                          items: const ['pcs', 'kg', 'bags', 'L']
                              .map((u) => DropdownMenuItem(
                                    value: u,
                                    child: Text(u),
                                  ))
                              .toList(),
                          onChanged: (v) =>
                              setState(() => _productUnit = v!),
                        ),
                      ),
                    ],
                  ),
                  if (widget.unit.tracksDamaged) ...[
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _damagedCtrl,
                      decoration: inputDeco('Damaged Pieces', '0'),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return null;
                        final damaged = int.tryParse(v.trim()) ?? 0;
                        final total =
                            int.tryParse(_totalCtrl.text.trim()) ?? 0;
                        if (damaged > total) return 'Cannot exceed total';
                        return null;
                      },
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Damaged pieces will be sent to Alpine Polymers for regrinding.',
                      style: TextStyle(fontSize: 11, color: Colors.grey[500]),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Materials used ─────────────────────────────────────────────
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const FormLabel('Materials Used'),
                      const Spacer(),
                      TextButton.icon(
                        onPressed: _addMaterialRow,
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add', style: TextStyle(fontSize: 13)),
                        style: TextButton.styleFrom(
                          foregroundColor: color,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                        ),
                      ),
                    ],
                  ),
                  if (_matRows.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        'Tap "Add" to record materials consumed in this batch.',
                        style:
                            TextStyle(fontSize: 12, color: Colors.grey[500]),
                      ),
                    ),
                  ...List.generate(
                    _matRows.length,
                    (i) => Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: _MaterialRowWidget(
                        row: _matRows[i],
                        index: i,
                        onRemove: () => _removeMaterialRow(i),
                      ),
                    ),
                  ),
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
                        'Notes (optional)', 'Batch remarks, shift info…'),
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
                icon: const Icon(Icons.precision_manufacturing_outlined),
                label: const Text('Save Production Batch',
                    style: TextStyle(fontSize: 16)),
              ),
            ),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  String get _productHint => switch (widget.unit) {
        UnitType.bkp => 'e.g., 200L Drum, 120L Barrel',
        UnitType.cpi => 'e.g., 500L Tank, 1000L Tank',
        UnitType.volgaPolymers => 'e.g., Compound A, Compound B',
        UnitType.alpinePolymers => 'e.g., Regrind Grade 2A',
        _ => 'Product name',
      };
}

// ── Material row data model ──────────────────────────────────────────────────

class _MaterialRow {
  final nameCtrl = TextEditingController();
  final qtyCtrl = TextEditingController();
  String unit = 'kg';

  void dispose() {
    nameCtrl.dispose();
    qtyCtrl.dispose();
  }
}

class _MaterialRowWidget extends StatefulWidget {
  final _MaterialRow row;
  final int index;
  final VoidCallback onRemove;
  const _MaterialRowWidget(
      {required this.row, required this.index, required this.onRemove});

  @override
  State<_MaterialRowWidget> createState() => _MaterialRowWidgetState();
}

class _MaterialRowWidgetState extends State<_MaterialRowWidget> {
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // index badge
        Container(
          width: 26,
          height: 26,
          margin: const EdgeInsets.only(top: 14, right: 8),
          decoration: BoxDecoration(
            color: Colors.grey[200],
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              '${widget.index + 1}',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        Expanded(
          flex: 5,
          child: TextFormField(
            controller: widget.row.nameCtrl,
            decoration: inputDeco('Material', 'e.g., HDPE'),
            textCapitalization: TextCapitalization.words,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          flex: 3,
          child: TextFormField(
            controller: widget.row.qtyCtrl,
            decoration: inputDeco('Qty', '0'),
            keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*'))
            ],
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 62,
          child: DropdownButtonFormField<String>(
            initialValue: widget.row.unit,
            decoration: inputDeco('', ''),
            isExpanded: true,
            items: const ['kg', 'g', 'L', 'pcs']
                .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                .toList(),
            onChanged: (v) => setState(() => widget.row.unit = v!),
          ),
        ),
        IconButton(
          onPressed: widget.onRemove,
          icon: const Icon(Icons.remove_circle_outline, color: Colors.red),
          padding: const EdgeInsets.only(top: 8),
          constraints: const BoxConstraints(),
        ),
      ],
    );
  }
}

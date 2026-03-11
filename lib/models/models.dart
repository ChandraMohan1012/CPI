import 'package:flutter/material.dart';

// ── Roles & Users ────────────────────────────────────────────────────────────

enum UserRole {
  admin,
  newGodownSupervisor,
  volgaSupervisor,
  alpineSupervisor,
  bkpSupervisor,
  cpiSupervisor,
  cpGodownSupervisor,
}

extension UserRoleDb on UserRole {
  /// DB string value stored in Supabase profiles.role column
  String get dbValue => switch (this) {
        UserRole.admin => 'admin',
        UserRole.newGodownSupervisor => 'new_godown_supervisor',
        UserRole.volgaSupervisor => 'volga_supervisor',
        UserRole.alpineSupervisor => 'alpine_supervisor',
        UserRole.bkpSupervisor => 'bkp_supervisor',
        UserRole.cpiSupervisor => 'cpi_supervisor',
        UserRole.cpGodownSupervisor => 'cp_godown_supervisor',
      };

  static UserRole fromDb(String v) => UserRole.values.firstWhere(
        (r) => r.dbValue == v,
        orElse: () => UserRole.newGodownSupervisor,
      );
}

extension UserRoleExt on UserRole {
  String get displayName => switch (this) {
        UserRole.admin => 'Administrator',
        UserRole.newGodownSupervisor => 'New Godown Supervisor',
        UserRole.volgaSupervisor => 'Volga Supervisor',
        UserRole.alpineSupervisor => 'Alpine Supervisor',
        UserRole.bkpSupervisor => 'BKP Supervisor',
        UserRole.cpiSupervisor => 'CPI Supervisor',
        UserRole.cpGodownSupervisor => 'CP Godown Supervisor',
      };

  /// Which units this role can access. Admin sees all.
  List<UnitType> get accessibleUnits => switch (this) {
        UserRole.admin => UnitType.values,
        UserRole.newGodownSupervisor => [UnitType.newGodown],
        UserRole.volgaSupervisor => [UnitType.volgaPolymers],
        UserRole.alpineSupervisor => [UnitType.alpinePolymers],
        UserRole.bkpSupervisor => [UnitType.bkp],
        UserRole.cpiSupervisor => [UnitType.cpi],
        UserRole.cpGodownSupervisor => [UnitType.cpGodown],
      };

  bool get isAdmin => this == UserRole.admin;

  /// Short label used in UI chips.
  String get label => displayName;
}

// ── UnitType DB helpers ───────────────────────────────────────────────────────

extension UnitTypeDb on UnitType {
  String get dbValue => switch (this) {
        UnitType.newGodown => 'new_godown',
        UnitType.volgaPolymers => 'volga_polymers',
        UnitType.alpinePolymers => 'alpine_polymers',
        UnitType.bkp => 'bkp',
        UnitType.cpi => 'cpi',
        UnitType.cpGodown => 'cp_godown',
      };

  static UnitType fromDb(String v) => UnitType.values.firstWhere(
        (u) => u.dbValue == v,
        orElse: () => UnitType.newGodown,
      );
}

extension TransactionTypeDb on TransactionType {
  String get dbValue => this == TransactionType.inward ? 'inward' : 'outward';

  static TransactionType fromDb(String v) =>
      v == 'inward' ? TransactionType.inward : TransactionType.outward;
}

class AppUser {
  final String id;
  final String name;
  final String email;
  final String mobile;
  final UserRole role;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.mobile,
    required this.role,
  });

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        name: json['name'] as String,
        email: json['email'] as String,
        mobile: (json['mobile'] as String?) ?? '',
        role: UserRoleDb.fromDb(json['role'] as String),
      );
}



enum UnitType {
  newGodown,
  volgaPolymers,
  alpinePolymers,
  bkp,
  cpi,
  cpGodown,
}

extension UnitTypeExt on UnitType {
  String get displayName => switch (this) {
        UnitType.newGodown => 'New Godown',
        UnitType.volgaPolymers => 'Volga Polymers',
        UnitType.alpinePolymers => 'Alpine Polymers',
        UnitType.bkp => 'BKP',
        UnitType.cpi => 'CPI',
        UnitType.cpGodown => 'CP Godown',
      };

  String get shortName => switch (this) {
        UnitType.newGodown => 'New Godown',
        UnitType.volgaPolymers => 'Volga',
        UnitType.alpinePolymers => 'Alpine',
        UnitType.bkp => 'BKP',
        UnitType.cpi => 'CPI',
        UnitType.cpGodown => 'CP Godown',
      };

  Color get color => switch (this) {
        UnitType.newGodown => const Color(0xFF37474F),
        UnitType.volgaPolymers => const Color(0xFF1B5E20),
        UnitType.alpinePolymers => const Color(0xFF004D40),
        UnitType.bkp => const Color(0xFF0D47A1),
        UnitType.cpi => const Color(0xFF4A148C),
        UnitType.cpGodown => const Color(0xFF3E2723),
      };

  IconData get icon => switch (this) {
        UnitType.newGodown => Icons.warehouse_outlined,
        UnitType.volgaPolymers => Icons.science_outlined,
        UnitType.alpinePolymers => Icons.recycling,
        UnitType.bkp => Icons.inventory_2_outlined,
        UnitType.cpi => Icons.water_drop_outlined,
        UnitType.cpGodown => Icons.store_outlined,
      };

  String get description => switch (this) {
        UnitType.newGodown => 'Volga manufactured & imported materials storage',
        UnitType.volgaPolymers => 'Primary raw material production',
        UnitType.alpinePolymers => 'Waste regrind & 2nd-grade materials',
        UnitType.bkp => 'Drums & barrels production',
        UnitType.cpi => 'Tanks (500–2000L) production',
        UnitType.cpGodown => 'Finished goods warehouse & sales',
      };

  bool get hasProduction => switch (this) {
        UnitType.bkp ||
        UnitType.cpi ||
        UnitType.volgaPolymers ||
        UnitType.alpinePolymers =>
          true,
        _ => false,
      };

  /// Only BKP and CPI track damaged pieces (finished goods production).
  bool get tracksDamaged => this == UnitType.bkp || this == UnitType.cpi;

  List<UnitType> get validSources => switch (this) {
        UnitType.newGodown => const [UnitType.volgaPolymers],
        UnitType.volgaPolymers => const [],
        UnitType.alpinePolymers => const [UnitType.bkp, UnitType.cpi],
        UnitType.bkp => const [
            UnitType.newGodown,
            UnitType.volgaPolymers,
            UnitType.alpinePolymers,
          ],
        UnitType.cpi => const [
            UnitType.newGodown,
            UnitType.volgaPolymers,
            UnitType.alpinePolymers,
          ],
        UnitType.cpGodown => const [UnitType.bkp, UnitType.cpi],
      };

  List<UnitType> get validDestinations => switch (this) {
        UnitType.newGodown => const [UnitType.bkp, UnitType.cpi],
        UnitType.volgaPolymers => const [UnitType.newGodown, UnitType.bkp, UnitType.cpi],
        UnitType.alpinePolymers => const [UnitType.bkp, UnitType.cpi],
        UnitType.bkp => const [UnitType.cpGodown, UnitType.alpinePolymers],
        UnitType.cpi => const [UnitType.cpGodown, UnitType.alpinePolymers],
        UnitType.cpGodown => const [],
      };
}

enum TransactionType { inward, outward }

class MaterialStock {
  final String id;
  final String name;
  final String unit;
  double quantity;

  MaterialStock({
    required this.id,
    required this.name,
    required this.unit,
    this.quantity = 0,
  });

  factory MaterialStock.fromJson(Map<String, dynamic> j) => MaterialStock(
        id: j['id'] as String,
        name: j['material_name'] as String,
        unit: j['material_unit'] as String,
        quantity: (j['quantity'] as num).toDouble(),
      );

  Map<String, dynamic> toJson(UnitType unitType) => {
        'id': id,
        'unit_type': unitType.dbValue,
        'material_name': name,
        'material_unit': unit,
        'quantity': quantity,
      };
}

class InventoryTransaction {
  final String id;
  final DateTime date;
  final UnitType unitType;
  final TransactionType type;
  final String materialName;
  final double quantity;
  final String materialUnit;
  final UnitType? counterpartUnit;
  final String? externalParty;
  final String? notes;

  InventoryTransaction({
    required this.id,
    required this.date,
    required this.unitType,
    required this.type,
    required this.materialName,
    required this.quantity,
    required this.materialUnit,
    this.counterpartUnit,
    this.externalParty,
    this.notes,
  });

  factory InventoryTransaction.fromJson(Map<String, dynamic> j) =>
      InventoryTransaction(
        id: j['id'] as String,
        date: DateTime.parse(j['date'] as String),
        unitType: UnitTypeDb.fromDb(j['unit_type'] as String),
        type: TransactionTypeDb.fromDb(j['transaction_type'] as String),
        materialName: j['material_name'] as String,
        quantity: (j['quantity'] as num).toDouble(),
        materialUnit: j['material_unit'] as String,
        counterpartUnit: j['counterpart_unit'] != null
            ? UnitTypeDb.fromDb(j['counterpart_unit'] as String)
            : null,
        externalParty: j['external_party'] as String?,
        notes: j['notes'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'unit_type': unitType.dbValue,
        'transaction_type': type.dbValue,
        'material_name': materialName,
        'quantity': quantity,
        'material_unit': materialUnit,
        'counterpart_unit': counterpartUnit?.dbValue,
        'external_party': externalParty,
        'notes': notes,
      };
}

class MaterialUsage {
  final String materialName;
  final double quantity;
  final String materialUnit;

  const MaterialUsage({
    required this.materialName,
    required this.quantity,
    required this.materialUnit,
  });
}

class ProductionEntry {
  final String id;
  final DateTime date;
  final UnitType unitType;
  final String productType;
  final List<MaterialUsage> materialsUsed;
  final int totalProduced;
  final int damaged;
  final String productUnit;
  final String? notes;

  int get goodPieces => totalProduced - damaged;

  const ProductionEntry({
    required this.id,
    required this.date,
    required this.unitType,
    required this.productType,
    required this.materialsUsed,
    required this.totalProduced,
    required this.damaged,
    required this.productUnit,
    this.notes,
  });

  factory ProductionEntry.fromJson(
    Map<String, dynamic> j,
    List<Map<String, dynamic>> usageRows,
  ) =>
      ProductionEntry(
        id: j['id'] as String,
        date: DateTime.parse(j['date'] as String),
        unitType: UnitTypeDb.fromDb(j['unit_type'] as String),
        productType: j['product_type'] as String,
        totalProduced: j['total_produced'] as int,
        damaged: j['damaged'] as int,
        productUnit: j['product_unit'] as String,
        notes: j['notes'] as String?,
        materialsUsed: usageRows
            .map((u) => MaterialUsage(
                  materialName: u['material_name'] as String,
                  quantity: (u['quantity'] as num).toDouble(),
                  materialUnit: u['material_unit'] as String,
                ))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'unit_type': unitType.dbValue,
        'product_type': productType,
        'total_produced': totalProduced,
        'damaged': damaged,
        'product_unit': productUnit,
        'notes': notes,
      };
}

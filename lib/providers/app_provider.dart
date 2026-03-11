import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/models.dart';

class AppProvider extends ChangeNotifier {
  // ── In-memory cache ────────────────────────────────────────────────────────
  final Map<UnitType, List<MaterialStock>> _stock = {};
  final Map<UnitType, List<InventoryTransaction>> _transactions = {};
  final Map<UnitType, List<ProductionEntry>> _production = {};

  // ── Realtime ───────────────────────────────────────────────────────────────
  RealtimeChannel? _realtimeChannel;
  final Set<UnitType> _subscribedUnits = {};

  /// No-op stub used by widget tests to satisfy the call-chain
  /// `AppProvider()..initSampleData()`. The live app uses Supabase instead.
  void initSampleData() {}

  AppUser? _currentUser;
  AppUser? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  bool _isRestoring = true;
  bool get isRestoring => _isRestoring;

  String? _error;
  String? get error => _error;

  final _db = Supabase.instance.client;

  // ── Auth ───────────────────────────────────────────────────────────────────

  /// Signs in with Supabase Auth, then loads the profile row.
  /// Returns null on success, error message on failure.
  Future<String?> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _db.auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      if (res.user == null) {
        _isLoading = false;
        notifyListeners();
        return 'Incorrect email or password.';
      }
      await _loadProfile(res.user!.id);
      _isLoading = false;
      notifyListeners();
      if (_currentUser == null) {
        await _db.auth.signOut();
        return 'Login succeeded but your account profile was not found.\nMake sure you have run the SQL schema and inserted your profile row in Supabase.';
      }
      return null;
    } on AuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return e.message;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Login failed: $e';
    }
  }

  /// Registers via Supabase Auth then inserts a profile row.
  /// Returns null on success, error message on failure.
  Future<String?> register({
    required String name,
    required String email,
    required String mobile,
    required String password,
    required UserRole role,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final res = await _db.auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
      );
      if (res.user == null) {
        _isLoading = false;
        notifyListeners();
        return 'Registration failed. Please try again.';
      }
      // Insert profile
      await _db.from('profiles').insert({
        'id': res.user!.id,
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'mobile': mobile.trim(),
        'role': role.dbValue,
      });
      await _loadProfile(res.user!.id);
      _isLoading = false;
      notifyListeners();
      return null;
    } on AuthException catch (e) {
      _isLoading = false;
      notifyListeners();
      return e.message;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Registration failed: $e';
    }
  }

  Future<void> logout() async {
    _unsubscribeRealtime();
    await _db.auth.signOut();
    _currentUser = null;
    _stock.clear();
    _transactions.clear();
    _production.clear();
    notifyListeners();
  }

  /// Called on app start if a session already exists (auto-login).
  Future<void> tryRestoreSession() async {
    _isRestoring = true;
    final session = _db.auth.currentSession;
    if (session != null) {
      try {
        await _loadProfile(session.user.id);
      } catch (_) {
        // Ignore — will stay logged out
      }
    }
    _isRestoring = false;
    notifyListeners();
  }

  Future<void> _loadProfile(String uid) async {
    final row = await _db
        .from('profiles')
        .select()
        .eq('id', uid)
        .maybeSingle();
    if (row != null) {
      _currentUser = AppUser.fromJson(row);
    }
  }

  // ── Data loading ───────────────────────────────────────────────────────────

  Future<void> loadUnit(UnitType unit) async {
    _isLoading = true;
    notifyListeners();
    try {
      await Future.wait([
        _fetchStock(unit),
        _fetchTransactions(unit),
        if (unit.hasProduction) _fetchProductions(unit),
      ]);
      _subscribedUnits.add(unit);
      _subscribeRealtime();
    } catch (e) {
      _error = 'Failed to load data: $e';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _fetchStock(UnitType unit) async {
    final rows = await _db
        .from('stock')
        .select()
        .eq('unit_type', unit.dbValue);
    _stock[unit] = (rows as List)
        .map((r) => MaterialStock.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  Future<void> _fetchTransactions(UnitType unit) async {
    final rows = await _db
        .from('transactions')
        .select()
        .eq('unit_type', unit.dbValue)
        .order('date', ascending: false);
    _transactions[unit] = (rows as List)
        .map((r) => InventoryTransaction.fromJson(r as Map<String, dynamic>))
        .toList();
  }

  Future<void> _fetchProductions(UnitType unit) async {
    final prodRows = await _db
        .from('production_entries')
        .select()
        .eq('unit_type', unit.dbValue)
        .order('date', ascending: false);

    final List<ProductionEntry> entries = [];
    for (final row in prodRows as List) {
      final usageRows = await _db
          .from('materials_used')
          .select()
          .eq('production_id', row['id'] as String);
      entries.add(ProductionEntry.fromJson(
        row as Map<String, dynamic>,
        (usageRows as List).cast<Map<String, dynamic>>(),
      ));
    }
    _production[unit] = entries;
  }

  // ── Accessors (read cache) ─────────────────────────────────────────────────

  List<MaterialStock> getStock(UnitType unit) =>
      List.unmodifiable(_stock[unit] ?? []);

  List<InventoryTransaction> getTransactions(UnitType unit) =>
      List.unmodifiable(_transactions[unit] ?? []);

  List<ProductionEntry> getProductions(UnitType unit) =>
      List.unmodifiable(_production[unit] ?? []);

  int getTransactionCount(UnitType unit) => (_transactions[unit] ?? []).length;

  int getProductionCount(UnitType unit) => (_production[unit] ?? []).length;

  double getTotalInward(UnitType unit) => (_transactions[unit] ?? [])
      .where((t) => t.type == TransactionType.inward)
      .fold(0, (sum, t) => sum + t.quantity);

  double getTotalOutward(UnitType unit) => (_transactions[unit] ?? [])
      .where((t) => t.type == TransactionType.outward)
      .fold(0, (sum, t) => sum + t.quantity);

  // ── Write operations ───────────────────────────────────────────────────────

  Future<void> addTransaction(InventoryTransaction transaction) async {
    // Optimistic update
    _transactions.putIfAbsent(transaction.unitType, () => []);
    _transactions[transaction.unitType]!.insert(0, transaction);
    _applyStockDelta(transaction.unitType, transaction.materialName,
        transaction.materialUnit,
        transaction.type == TransactionType.inward
            ? transaction.quantity
            : -transaction.quantity);
    notifyListeners();

    // Persist
    await _db.from('transactions').insert(transaction.toJson());
    await _upsertStock(transaction.unitType);
  }

  Future<void> addProductionEntry(ProductionEntry entry) async {
    // Optimistic update
    _production.putIfAbsent(entry.unitType, () => []);
    _production[entry.unitType]!.insert(0, entry);

    _stock.putIfAbsent(entry.unitType, () => []);
    for (final usage in entry.materialsUsed) {
      _applyStockDelta(entry.unitType, usage.materialName, usage.materialUnit,
          -usage.quantity);
    }
    if (!entry.unitType.tracksDamaged) {
      _applyStockDelta(entry.unitType, entry.productType, entry.productUnit,
          entry.totalProduced.toDouble());
    }
    notifyListeners();

    // Persist
    await _db.from('production_entries').insert(entry.toJson());
    for (final usage in entry.materialsUsed) {
      await _db.from('materials_used').insert({
        'production_id': entry.id,
        'material_name': usage.materialName,
        'quantity': usage.quantity,
        'material_unit': usage.materialUnit,
      });
    }
    await _upsertStock(entry.unitType);
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  void _applyStockDelta(
      UnitType unit, String name, String materialUnit, double delta) {
    _stock.putIfAbsent(unit, () => []);
    final stocks = _stock[unit]!;
    final idx = stocks.indexWhere((s) => s.name == name);
    if (idx >= 0) {
      stocks[idx].quantity =
          (stocks[idx].quantity + delta).clamp(0, double.maxFinite);
    } else if (delta > 0) {
      stocks.add(MaterialStock(
        id: '${unit.name}_${name.toLowerCase().replaceAll(' ', '_')}',
        name: name,
        unit: materialUnit,
        quantity: delta,
      ));
    }
  }

  // ── Low stock helpers ──────────────────────────────────────────────────────

  static const double kLowStockThreshold = 100;

  bool isLowStock(MaterialStock s) => s.quantity < kLowStockThreshold;

  List<MaterialStock> getLowStockItems(UnitType unit) =>
      (_stock[unit] ?? []).where(isLowStock).toList();

  int get totalLowStockCount =>
      UnitType.values.expand((u) => getLowStockItems(u)).length;

  // ── Delete / update ────────────────────────────────────────────────────────

  Future<void> deleteTransaction(String id, UnitType unit) async {
    final idx = _transactions[unit]?.indexWhere((t) => t.id == id) ?? -1;
    if (idx < 0) return;
    final tx = _transactions[unit]![idx];
    _applyStockDelta(
      unit, tx.materialName, tx.materialUnit,
      tx.type == TransactionType.inward ? -tx.quantity : tx.quantity,
    );
    _transactions[unit]!.removeAt(idx);
    notifyListeners();
    await _db.from('transactions').delete().eq('id', id);
    await _upsertStock(unit);
  }

  Future<void> deleteProductionEntry(String id, UnitType unit) async {
    final idx = _production[unit]?.indexWhere((p) => p.id == id) ?? -1;
    if (idx < 0) return;
    final entry = _production[unit]![idx];
    for (final usage in entry.materialsUsed) {
      _applyStockDelta(
          unit, usage.materialName, usage.materialUnit, usage.quantity);
    }
    if (!entry.unitType.tracksDamaged) {
      _applyStockDelta(
          unit, entry.productType, entry.productUnit,
          -entry.totalProduced.toDouble());
    }
    _production[unit]!.removeAt(idx);
    notifyListeners();
    await _db.from('production_entries').delete().eq('id', id);
    await _upsertStock(unit);
  }

  Future<void> updateTransaction(
      InventoryTransaction old, InventoryTransaction updated) async {
    final idx =
        _transactions[old.unitType]?.indexWhere((t) => t.id == old.id) ?? -1;
    if (idx >= 0) {
      _applyStockDelta(
        old.unitType, old.materialName, old.materialUnit,
        old.type == TransactionType.inward ? -old.quantity : old.quantity,
      );
      _transactions[old.unitType]!.removeAt(idx);
    }
    _transactions.putIfAbsent(updated.unitType, () => []);
    _transactions[updated.unitType]!.insert(0, updated);
    _applyStockDelta(
      updated.unitType, updated.materialName, updated.materialUnit,
      updated.type == TransactionType.inward
          ? updated.quantity
          : -updated.quantity,
    );
    notifyListeners();
    await _db.from('transactions').delete().eq('id', old.id);
    await _db.from('transactions').insert(updated.toJson());
    await _upsertStock(updated.unitType);
  }

  Future<void> loadAllUnits() async {
    _isLoading = true;
    notifyListeners();
    try {
      await Future.wait(UnitType.values.map((u) async {
        await _fetchStock(u);
        await _fetchTransactions(u);
        if (u.hasProduction) await _fetchProductions(u);
        _subscribedUnits.add(u);
      }));
      _subscribeRealtime();
    } catch (e) {
      _error = 'Failed to load data: $e';
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _upsertStock(UnitType unit) async {
    final stocks = _stock[unit] ?? [];
    for (final s in stocks) {
      await _db.from('stock').upsert(s.toJson(unit));
    }
  }

  // ── Realtime subscriptions ────────────────────────────────────────────────

  /// Start (or re-use) a single channel that listens to all three tables.
  /// When any row changes on another device, we re-fetch that unit.
  void _subscribeRealtime() {
    if (_realtimeChannel != null) return; // already subscribed

    _realtimeChannel = _db
        .channel('app_realtime')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'transactions',
          callback: (payload) => _onRemoteChange(payload, 'unit_type'),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'stock',
          callback: (payload) => _onRemoteChange(payload, 'unit_type'),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'production_entries',
          callback: (payload) => _onRemoteChange(payload, 'unit_type'),
        )
        .subscribe();
  }

  /// Parse which unit changed and re-fetch it silently in the background.
  void _onRemoteChange(PostgresChangePayload payload, String unitField) {
    final record = payload.newRecord.isNotEmpty
        ? payload.newRecord
        : payload.oldRecord;
    final dbValue = record[unitField] as String?;
    if (dbValue == null) return;

    UnitType? unit;
    for (final u in UnitType.values) {
      if (u.dbValue == dbValue) {
        unit = u;
        break;
      }
    }
    if (unit == null) return;
    if (!_subscribedUnits.contains(unit)) return; // not loaded yet

    // Silently refresh in background
    _silentRefresh(unit);
  }

  Future<void> _silentRefresh(UnitType unit) async {
    try {
      await Future.wait([
        _fetchStock(unit),
        _fetchTransactions(unit),
        if (unit.hasProduction) _fetchProductions(unit),
      ]);
      notifyListeners();
    } catch (_) {
      // Ignore refresh errors
    }
  }

  void _unsubscribeRealtime() {
    _realtimeChannel?.unsubscribe();
    _realtimeChannel = null;
    _subscribedUnits.clear();
  }
}

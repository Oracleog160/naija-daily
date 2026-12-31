import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/models.dart';

/// All database access lives here. Screens never query Supabase directly.
/// When the backend is not configured (no --dart-define values) every read
/// returns an empty list so the UI shows honest empty states — no sample
/// or invented prices, jobs or listings are ever fabricated.
class Repositories {
  Repositories(this.client);
  final SupabaseClient? client;

  bool get configured => client != null;
  String? get userId => client?.auth.currentUser?.id;

  SupabaseClient get _c {
    final c = client;
    if (c == null) throw StateError('Backend not configured');
    return c;
  }

  // ---------- Catalog (PriceCheck structure) ----------
  Future<List<Category>> productCategories() async {
    if (!configured) return [];
    final rows = await _c.from('product_categories').select().order('name');
    return rows.map(Category.fromJson).toList();
  }

  Future<List<Product>> products({String query = '', String? categoryId}) async {
    if (!configured) return [];
    var q = _c
        .from('products')
        .select('*, product_categories(name)')
        .eq('is_active', true);
    if (categoryId != null) q = q.eq('category_id', categoryId);
    if (query.trim().isNotEmpty) q = q.ilike('name', '%${query.trim()}%');
    final rows = await q.order('name').limit(100);
    return rows.map(Product.fromJson).toList();
  }

  Future<List<Market>> markets({String query = ''}) async {
    if (!configured) return [];
    var q = _c.from('markets').select('*, cities(name)').eq('is_active', true);
    if (query.trim().isNotEmpty) q = q.ilike('name', '%${query.trim()}%');
    final rows = await q.order('name').limit(100);
    return rows.map(Market.fromJson).toList();
  }

  /// A signed-in user may suggest a market that is not listed yet. It is
  /// stored inactive (RLS enforces this) until an admin verifies it.
  Future<Market> suggestMarket(String name) async {
    final row = await _c
        .from('markets')
        .insert({'name': name.trim(), 'is_active': false, 'created_by': userId})
        .select()
        .single();
    return Market.fromJson(row);
  }

  // ---------- Prices ----------
  /// Public prices only: RLS already hides pending/rejected/expired rows
  /// from everyone except the contributor and moderators.
  Future<List<PriceReport>> latestPrices({int limit = 30}) async {
    if (!configured) return [];
    final rows = await _c
        .from('price_reports')
        .select('*, products(name), markets(name)')
        .inFilter('status', ['community_reported', 'verified'])
        .gt('expires_at', DateTime.now().toUtc().toIso8601String())
        .order('submitted_at', ascending: false)
        .limit(limit);
    return rows.map(PriceReport.fromJson).toList();
  }

  Future<List<PriceReport>> pricesForProduct(String productId) async {
    if (!configured) return [];
    final rows = await _c
        .from('price_reports')
        .select('*, products(name), markets(name)')
        .eq('product_id', productId)
        .inFilter('status', ['community_reported', 'verified'])
        .gt('expires_at', DateTime.now().toUtc().toIso8601String())
        .order('price_ngn');
    return rows.map(PriceReport.fromJson).toList();
  }

  /// Submissions always enter as pending; the database/RLS forbids a
  /// contributor from marking their own report verified.
  Future<void> submitPrice({
    required String productId,
    required String marketId,
    required num priceNgn,
    required num quantity,
    required String unit,
    String? note,
  }) async {
    await _c.from('price_reports').insert({
      'product_id': productId,
      'market_id': marketId,
      'price_ngn': priceNgn,
      'quantity': quantity,
      'unit': unit,
      'status': 'pending',
      'contributor_id': userId,
      'note': note,
    });
  }

  Future<void> reportPrice(String priceReportId, String reason) async {
    await _c.from('user_reports').insert({
      'reporter_id': userId,
      'target_type': 'price_report',
      'target_id': priceReportId,
      'price_report_id': priceReportId,
      'reason': reason,
    });
  }

  // ---------- Saved ----------
  Future<List<Product>> savedProducts() async {
    if (!configured || userId == null) return [];
    final rows = await _c
        .from('saved_products')
        .select('product_id, products(*, product_categories(name))')
        .eq('user_id', userId!);
    return rows
        .map((r) => r['products'])
        .whereType<Map<String, dynamic>>()
        .map(Product.fromJson)
        .toList();
  }

  Future<Set<String>> savedProductIds() async =>
      (await savedProducts()).map((p) => p.id).toSet();

  Future<void> setSaved(String productId, bool saved) async {
    if (saved) {
      await _c.from('saved_products')
          .upsert({'user_id': userId, 'product_id': productId});
    } else {
      await _c.from('saved_products')
          .delete()
          .eq('user_id', userId!)
          .eq('product_id', productId);
    }
  }

  // ---------- Profile ----------
  Future<UserProfile?> myProfile() async {
    if (!configured || userId == null) return null;
    final row =
        await _c.from('user_profiles').select().eq('id', userId!).maybeSingle();
    return row == null ? null : UserProfile.fromJson(row);
  }

  Future<void> updateMyProfile({String? displayName, String? language}) async {
    await _c.from('user_profiles').upsert({
      'id': userId,
      if (displayName != null) 'display_name': displayName,
      if (language != null) 'language': language,
    });
  }

  Future<List<AppNotification>> myNotifications() async {
    if (!configured || userId == null) return [];
    final rows = await _c
        .from('notifications')
        .select()
        .eq('user_id', userId!)
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(AppNotification.fromJson).toList();
  }

  // ---------- Jobs / Services / Marketplace (approved rows only) ----------
  Future<List<Job>> jobs({String query = ''}) async {
    if (!configured) return [];
    var q = _c.from('jobs').select().eq('status', 'approved');
    if (query.trim().isNotEmpty) q = q.ilike('title', '%${query.trim()}%');
    final rows = await q.order('created_at', ascending: false).limit(50);
    return rows.map(Job.fromJson).toList();
  }

  Future<List<ServiceListing>> services({String query = ''}) async {
    if (!configured) return [];
    var q = _c
        .from('service_listings')
        .select('*, vendors(business_name)')
        .eq('status', 'approved');
    if (query.trim().isNotEmpty) q = q.ilike('title', '%${query.trim()}%');
    final rows = await q.order('created_at', ascending: false).limit(50);
    return rows.map(ServiceListing.fromJson).toList();
  }

  Future<List<MarketplaceListing>> listings({String query = ''}) async {
    if (!configured) return [];
    var q = _c.from('marketplace_listings').select().eq('status', 'approved');
    if (query.trim().isNotEmpty) q = q.ilike('title', '%${query.trim()}%');
    final rows = await q.order('created_at', ascending: false).limit(50);
    return rows.map(MarketplaceListing.fromJson).toList();
  }

  // ---------- Budget (private, owner-only by RLS) ----------
  Future<List<BudgetEntry>> budgetEntries() async {
    if (!configured || userId == null) return [];
    final rows = await _c
        .from('budget_entries')
        .select()
        .eq('user_id', userId!)
        .order('entry_date', ascending: false)
        .limit(200);
    return rows.map(BudgetEntry.fromJson).toList();
  }

  Future<void> addBudgetEntry(BudgetEntry entry) async =>
      _c.from('budget_entries').insert(entry.toInsert(userId!));

  Future<void> deleteBudgetEntry(String id) async =>
      _c.from('budget_entries').delete().eq('id', id);

  // ---------- Ads (clearly labelled sponsored in UI) ----------
  Future<List<Map<String, dynamic>>> activeAds(String placement) async {
    if (!configured) return [];
    final rows = await _c
        .from('advertisements')
        .select()
        .eq('placement', placement)
        .eq('is_active', true)
        .limit(10);
    final now = DateTime.now().toUtc();
    bool inWindow(Map<String, dynamic> ad) {
      final starts = DateTime.tryParse('${ad['starts_at'] ?? ''}');
      final ends = DateTime.tryParse('${ad['ends_at'] ?? ''}');
      return (starts == null || !starts.isAfter(now)) &&
          (ends == null || !ends.isBefore(now));
    }
    return rows.where(inWindow).take(3).toList();
  }

  // ---------- Admin / moderation ----------
  Future<List<PriceReport>> pendingPrices() async {
    if (!configured) return [];
    final rows = await _c
        .from('price_reports')
        .select('*, products(name), markets(name)')
        .eq('status', 'pending')
        .order('submitted_at')
        .limit(50);
    return rows.map(PriceReport.fromJson).toList();
  }

  Future<void> moderatePrice(
      String reportId, PriceStatus decision, {String? reason}) async {
    await _c.from('price_reports')
        .update({'status': decision.dbValue}).eq('id', reportId);
    await _c.from('price_verifications').insert({
      'price_report_id': reportId,
      'verifier_id': userId,
      'decision': decision.dbValue,
      'reason': reason,
    });
  }
}

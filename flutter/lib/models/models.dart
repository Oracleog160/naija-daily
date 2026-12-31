/// Data models mirroring supabase/schema.sql. Every price/salary field is
/// nullable: "not stated" in the database must stay "Not stated" on screen.
library;

num? _num(Object? v) => v is num ? v : num.tryParse('${v ?? ''}');
DateTime? _date(Object? v) => DateTime.tryParse('${v ?? ''}');

enum PriceStatus { pending, communityReported, verified, rejected, expired }

PriceStatus priceStatusFrom(String? v) => switch (v) {
      'community_reported' => PriceStatus.communityReported,
      'verified' => PriceStatus.verified,
      'rejected' => PriceStatus.rejected,
      'expired' => PriceStatus.expired,
      _ => PriceStatus.pending,
    };

extension PriceStatusDb on PriceStatus {
  String get dbValue => switch (this) {
        PriceStatus.communityReported => 'community_reported',
        PriceStatus.verified => 'verified',
        PriceStatus.rejected => 'rejected',
        PriceStatus.expired => 'expired',
        PriceStatus.pending => 'pending',
      };
}

class Category {
  const Category({required this.id, required this.name, this.icon});
  final String id;
  final String name;
  final String? icon;
  factory Category.fromJson(Map<String, dynamic> j) => Category(
      id: '${j['id']}', name: '${j['name'] ?? ''}', icon: j['icon'] as String?);
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.defaultUnit,
    this.categoryName,
    this.imageUrl,
  });
  final String id;
  final String name;
  final String defaultUnit;
  final String? categoryName;
  final String? imageUrl;
  factory Product.fromJson(Map<String, dynamic> j) => Product(
        id: '${j['id']}',
        name: '${j['name'] ?? ''}',
        defaultUnit: '${j['default_unit'] ?? ''}',
        categoryName:
            (j['product_categories'] as Map?)?['name'] as String?,
        imageUrl: j['image_url'] as String?,
      );
}

class Market {
  const Market({required this.id, required this.name, this.address, this.cityName});
  final String id;
  final String name;
  final String? address;
  final String? cityName;
  factory Market.fromJson(Map<String, dynamic> j) => Market(
        id: '${j['id']}',
        name: '${j['name'] ?? ''}',
        address: j['address'] as String?,
        cityName: (j['cities'] as Map?)?['name'] as String?,
      );
}

class PriceReport {
  const PriceReport({
    required this.id,
    required this.productId,
    required this.marketId,
    required this.priceNgn,
    required this.quantity,
    required this.unit,
    required this.status,
    this.productName,
    this.marketName,
    this.note,
    this.submittedAt,
    this.expiresAt,
  });
  final String id;
  final String productId;
  final String marketId;
  final num priceNgn;
  final num quantity;
  final String unit;
  final PriceStatus status;
  final String? productName;
  final String? marketName;
  final String? note;
  final DateTime? submittedAt;
  final DateTime? expiresAt;

  /// Comparison key: prices are only ever compared within the same
  /// product + unit + quantity, never across different units.
  String get comparisonKey => '$productId|$unit|$quantity';

  factory PriceReport.fromJson(Map<String, dynamic> j) => PriceReport(
        id: '${j['id']}',
        productId: '${j['product_id']}',
        marketId: '${j['market_id']}',
        priceNgn: _num(j['price_ngn']) ?? 0,
        quantity: _num(j['quantity']) ?? 1,
        unit: '${j['unit'] ?? ''}',
        status: priceStatusFrom(j['status'] as String?),
        productName: (j['products'] as Map?)?['name'] as String?,
        marketName: (j['markets'] as Map?)?['name'] as String?,
        note: j['note'] as String?,
        submittedAt: _date(j['submitted_at']),
        expiresAt: _date(j['expires_at']),
      );
}

class UserProfile {
  const UserProfile({
    required this.id,
    this.displayName,
    this.phone,
    this.language = 'en',
    this.role = 'user',
    this.stateId,
  });
  final String id;
  final String? displayName;
  final String? phone;
  final String language;
  final String role; // user | vendor | moderator | admin
  final int? stateId;
  bool get isAdmin => role == 'admin';
  bool get isModerator => role == 'moderator' || isAdmin;
  factory UserProfile.fromJson(Map<String, dynamic> j) => UserProfile(
        id: '${j['id']}',
        displayName: j['display_name'] as String?,
        phone: j['phone'] as String?,
        language: '${j['language'] ?? 'en'}',
        role: '${j['role'] ?? 'user'}',
        stateId: (j['state_id'] as num?)?.toInt(),
      );
}

class Job {
  const Job({
    required this.id,
    required this.title,
    this.companyName,
    this.locationText,
    this.jobType,
    this.salaryMinNgn,
    this.salaryMaxNgn,
    this.description,
    this.status = 'pending',
    this.createdAt,
  });
  final String id;
  final String title;
  final String? companyName;
  final String? locationText;
  final String? jobType;
  final num? salaryMinNgn; // null = not stated, never guessed
  final num? salaryMaxNgn;
  final String? description;
  final String status;
  final DateTime? createdAt;
  factory Job.fromJson(Map<String, dynamic> j) => Job(
        id: '${j['id']}',
        title: '${j['title'] ?? ''}',
        companyName: j['company_name'] as String?,
        locationText: j['location_text'] as String?,
        jobType: j['job_type'] as String?,
        salaryMinNgn: _num(j['salary_min_ngn']),
        salaryMaxNgn: _num(j['salary_max_ngn']),
        description: j['description'] as String?,
        status: '${j['status'] ?? 'pending'}',
        createdAt: _date(j['created_at']),
      );
}

class Vendor {
  const Vendor({
    required this.id,
    required this.businessName,
    this.locationText,
    this.isVerified = false,
    this.ratingAvg,
    this.reviewCount = 0,
  });
  final String id;
  final String businessName;
  final String? locationText;
  final bool isVerified;
  final num? ratingAvg;
  final int reviewCount;
  factory Vendor.fromJson(Map<String, dynamic> j) => Vendor(
        id: '${j['id']}',
        businessName: '${j['business_name'] ?? ''}',
        locationText: j['location_text'] as String?,
        isVerified: j['is_verified'] == true,
        ratingAvg: _num(j['rating_avg']),
        reviewCount: (j['review_count'] as num?)?.toInt() ?? 0,
      );
}

class ServiceListing {
  const ServiceListing({
    required this.id,
    required this.title,
    this.vendorName,
    this.locationText,
    this.priceFromNgn,
    this.description,
    this.status = 'pending',
  });
  final String id;
  final String title;
  final String? vendorName;
  final String? locationText;
  final num? priceFromNgn;
  final String? description;
  final String status;
  factory ServiceListing.fromJson(Map<String, dynamic> j) => ServiceListing(
        id: '${j['id']}',
        title: '${j['title'] ?? ''}',
        vendorName: (j['vendors'] as Map?)?['business_name'] as String?,
        locationText: j['location_text'] as String?,
        priceFromNgn: _num(j['price_from_ngn']),
        description: j['description'] as String?,
        status: '${j['status'] ?? 'pending'}',
      );
}

class MarketplaceListing {
  const MarketplaceListing({
    required this.id,
    required this.title,
    this.priceNgn,
    this.condition,
    this.locationText,
    this.description,
    this.imageUrl,
    this.status = 'pending',
  });
  final String id;
  final String title;
  final num? priceNgn;
  final String? condition; // new | used
  final String? locationText;
  final String? description;
  final String? imageUrl;
  final String status;
  factory MarketplaceListing.fromJson(Map<String, dynamic> j) =>
      MarketplaceListing(
        id: '${j['id']}',
        title: '${j['title'] ?? ''}',
        priceNgn: _num(j['price_ngn']),
        condition: j['condition'] as String?,
        locationText: j['location_text'] as String?,
        description: j['description'] as String?,
        imageUrl: j['image_url'] as String?,
        status: '${j['status'] ?? 'pending'}',
      );
}

/// Private budget row. RLS: owner-only, never public.
class BudgetEntry {
  const BudgetEntry({
    this.id,
    required this.kind, // income | expense
    required this.title,
    required this.amountNgn,
    this.category,
    this.entryDate,
    this.note,
  });
  final String? id;
  final String kind;
  final String title;
  final num amountNgn;
  final String? category;
  final DateTime? entryDate;
  final String? note;
  factory BudgetEntry.fromJson(Map<String, dynamic> j) => BudgetEntry(
        id: '${j['id']}',
        kind: '${j['kind'] ?? 'expense'}',
        title: '${j['title'] ?? ''}',
        amountNgn: _num(j['amount_ngn']) ?? 0,
        category: j['category'] as String?,
        entryDate: _date(j['entry_date']),
        note: j['note'] as String?,
      );
  Map<String, dynamic> toInsert(String userId) => {
        'user_id': userId,
        'kind': kind,
        'title': title,
        'amount_ngn': amountNgn,
        'category': category,
        'entry_date': (entryDate ?? DateTime.now()).toIso8601String(),
        'note': note,
      };
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    this.body,
    this.isRead = false,
    this.createdAt,
  });
  final String id;
  final String title;
  final String? body;
  final bool isRead;
  final DateTime? createdAt;
  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
        id: '${j['id']}',
        title: '${j['title'] ?? ''}',
        body: j['body'] as String?,
        isRead: j['is_read'] == true,
        createdAt: _date(j['created_at']),
      );
}

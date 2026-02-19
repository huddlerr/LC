class OfferModel {
  final String id;
  final String businessId;
  final String title;
  final String description;
  final String type;
  final double discountPercentage;
  final double? fixedAmount;
  final double actualPrice;
  final double discountedPrice;
  final int redemptions;
  final int monthlyRedemptions;
  final int totalRedemptions;
  final double rating;
  final String status; // 'active', 'inactive', 'expired'
  final DateTime createdAt;
  final DateTime? startDate;
  final DateTime? expiresAt;
  final String? imageUrl;
  final String location;
  final double latitude;
  final double longitude;
  final String startTime;
  final String endTime;
  final String discountType; // 'percentage', 'fixed', 'bogo', etc.

  OfferModel({
    required this.id,
    required this.businessId,
    required this.title,
    required this.description,
    required this.type,
    required this.discountPercentage,
    this.fixedAmount,
    this.redemptions = 0,
    this.monthlyRedemptions = 0,
    this.totalRedemptions = 0,
    this.rating = 0.0,
    this.status = 'active',
    required this.createdAt,
    this.startDate,
    this.expiresAt,
    this.imageUrl,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.startTime,
    required this.endTime,
    required this.discountType,
    required this.actualPrice,
    required this.discountedPrice,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'businessId': businessId,
      'title': title,
      'description': description,
      'type': type,
      'discountPercentage': discountPercentage,
      'fixedAmount': fixedAmount,
      'actualPrice': actualPrice,
      'discountedPrice': discountedPrice,
      'redemptions': redemptions,
      'monthlyRedemptions': monthlyRedemptions,
      'totalRedemptions': totalRedemptions,
      'rating': rating,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'startDate': startDate?.toIso8601String(),
      'expiresAt': expiresAt?.toIso8601String(),
      'imageUrl': imageUrl,
      'location': location,
      'latitude': latitude,
      'longitude': longitude,
      'startTime': startTime,
      'endTime': endTime,
      'discountType': discountType,
    };
  }

  factory OfferModel.fromMap(Map<String, dynamic> map) {
    return OfferModel(
      id: map['id'] ?? '',
      businessId: map['businessId'] ?? '',
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      type: map['type'] ?? '',
      discountPercentage: (map['discountPercentage'] ?? 0.0).toDouble(),
      fixedAmount: map['fixedAmount']?.toDouble(),
      redemptions: map['redemptions'] ?? 0,
      monthlyRedemptions: map['monthlyRedemptions'] ?? 0,
      totalRedemptions: map['totalRedemptions'] ?? 0,
      rating: (map['rating'] ?? 0.0).toDouble(),
      status: map['status'] ?? 'active',
      createdAt: DateTime.parse(
        map['createdAt'] ?? DateTime.now().toIso8601String(),
      ),
      startDate: map['startDate'] != null
          ? DateTime.parse(map['startDate'])
          : null,
      expiresAt: map['expiresAt'] != null
          ? DateTime.parse(map['expiresAt'])
          : null,
      imageUrl: map['imageUrl'],
      location: map['location'] ?? '',
      latitude: (map['latitude'] ?? 0.0).toDouble(),
      longitude: (map['longitude'] ?? 0.0).toDouble(),
      startTime: map['startTime'] ?? '',
      endTime: map['endTime'] ?? '',
      discountType: map['discountType'] ?? '',
      actualPrice: (map['actualPrice'] ?? 0.0).toDouble(),
      discountedPrice: (map['discountedPrice'] ?? 0.0).toDouble(),
    );
  }

  OfferModel copyWith({
    String? id,
    String? businessId,
    String? title,
    String? description,
    String? type,
    double? discountPercentage,
    double? fixedAmount,
    int? redemptions,
    int? monthlyRedemptions,
    int? totalRedemptions,
    double? rating,
    String? status,
    DateTime? createdAt,
    DateTime? startDate,
    DateTime? expiresAt,
    String? imageUrl,
    String? location,
    double? latitude,
    double? longitude,
    String? startTime,
    String? endTime,
    String? discountType,
    double? actualPrice,
    double? discountedPrice,
  }) {
    return OfferModel(
      id: id ?? this.id,
      businessId: businessId ?? this.businessId,
      title: title ?? this.title,
      description: description ?? this.description,
      type: type ?? this.type,
      discountPercentage: discountPercentage ?? this.discountPercentage,
      fixedAmount: fixedAmount ?? this.fixedAmount,
      redemptions: redemptions ?? this.redemptions,
      monthlyRedemptions: monthlyRedemptions ?? this.monthlyRedemptions,
      totalRedemptions: totalRedemptions ?? this.totalRedemptions,
      rating: rating ?? this.rating,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      startDate: startDate ?? this.startDate,
      expiresAt: expiresAt ?? this.expiresAt,
      imageUrl: imageUrl ?? this.imageUrl,
      location: location ?? this.location,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      discountType: discountType ?? this.discountType,
      actualPrice: actualPrice ?? this.actualPrice,
      discountedPrice: discountedPrice ?? this.discountedPrice,
    );
  }

  // Sample data for testing
  static List<OfferModel> getSampleOffers() {
    return [
      OfferModel(
        id: '1',
        businessId: 'business1',
        title: '20% Off Pizza',
        description: 'Get 20% off on all pizza orders',
        type: 'Discount',
        discountPercentage: 20.0,
        actualPrice: 100.0,
        discountedPrice: 80.0,
        redemptions: 45,
        monthlyRedemptions: 12,
        totalRedemptions: 45,
        rating: 4.5,
        status: 'active',
        createdAt: DateTime.now().subtract(const Duration(days: 5)),
        expiresAt: DateTime.now().add(const Duration(days: 25)),
        location: 'Downtown Restaurant',
        latitude: 37.7749,
        longitude: -122.4194,
        startTime: '10:00',
        endTime: '22:00',
        discountType: 'percentage',
      ),
      OfferModel(
        id: '2',
        businessId: 'business1',
        title: 'Free Coffee with Pastry',
        description: 'Buy any pastry and get a free coffee',
        type: 'Deal',
        discountPercentage: 100.0, // 100% off (free)
        actualPrice: 10.0,
        discountedPrice: 0.0,
        redemptions: 23,
        monthlyRedemptions: 8,
        totalRedemptions: 23,
        rating: 4.2,
        status: 'active',
        createdAt: DateTime.now().subtract(const Duration(days: 3)),
        expiresAt: DateTime.now().add(const Duration(days: 15)),
        location: 'Coffee Corner',
        latitude: 37.7849,
        longitude: -122.4094,
        startTime: '07:00',
        endTime: '18:00',
        discountType: 'bogo',
      ),
      OfferModel(
        id: '3',
        businessId: 'business1',
        title: '50% Off Gym Membership',
        description: 'Limited time offer on annual gym membership',
        type: 'Promotion',
        discountPercentage: 50.0,
        actualPrice: 1000.0,
        discountedPrice: 500.0,
        redemptions: 12,
        monthlyRedemptions: 0,
        totalRedemptions: 12,
        rating: 4.8,
        status: 'inactive',
        createdAt: DateTime.now().subtract(const Duration(days: 10)),
        expiresAt: DateTime.now().subtract(const Duration(days: 2)),
        location: 'Fitness Center',
        latitude: 37.7649,
        longitude: -122.4294,
        startTime: '06:00',
        endTime: '23:00',
        discountType: 'percentage',
      ),
    ];
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String accountType; // 'customer' or 'business'
  final String status; // 'pending', 'verified', 'rejected'
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? profileImagePath;
  final String? idImagePath;
  final String? documentImagePath;
  final String? businessLocation;
  final double? businessLatitude;
  final String? businessType;
  final double? businessLongitude;
  final String? customerLocation; // Customer location name
  final double? customerLatitude; // Customer location latitude
  final double? customerLongitude; // Customer location longitude
  final DateTime?
  lastLocationChangeAt; // Track when customer last changed location
  final String? fcmToken;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.accountType,
    required this.status,
    required this.createdAt,
    this.updatedAt,
    this.profileImagePath,
    this.idImagePath,
    this.businessType,
    this.documentImagePath,
    this.businessLocation,
    this.businessLatitude,
    this.businessLongitude,
    this.customerLocation,
    this.customerLatitude,
    this.customerLongitude,
    this.lastLocationChangeAt,
    this.fcmToken,
  });

  // Convert UserModel to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'accountType': accountType,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt?.toIso8601String(),
      'profileImagePath': profileImagePath,
      'idImagePath': idImagePath,
      'documentImagePath': documentImagePath,
      'businessLocation': businessLocation,
      'businessLatitude': businessLatitude,
      'businessLongitude': businessLongitude,
      'businessType': businessType,
      'customerLocation': customerLocation,
      'customerLatitude': customerLatitude,
      'customerLongitude': customerLongitude,
      'lastLocationChangeAt': lastLocationChangeAt?.toIso8601String(),
      'fcmToken': fcmToken,
    };
  }

  // Create UserModel from Map (from Firestore)
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      phone: map['phone'] ?? '',
      accountType: map['accountType'] ?? '',
      status: map['status'] ?? 'pending',
      createdAt: _parseDateTime(map['createdAt']),
      updatedAt: map['updatedAt'] != null
          ? _parseDateTime(map['updatedAt'])
          : null,
      profileImagePath: map['profileImagePath'],
      idImagePath: map['idImagePath'],
      documentImagePath: map['documentImagePath'],
      businessLocation: map['businessLocation'],
      businessLatitude: map['businessLatitude']?.toDouble(),
      businessLongitude: map['businessLongitude']?.toDouble(),
      businessType: map['businessType'] ?? '',
      customerLocation: map['customerLocation'],
      customerLatitude: map['customerLatitude']?.toDouble(),
      customerLongitude: map['customerLongitude']?.toDouble(),
      lastLocationChangeAt: map['lastLocationChangeAt'] != null
          ? _parseDateTime(map['lastLocationChangeAt'])
          : null,
      fcmToken: map['fcmToken'],
    );
  }

  // Create a copy of UserModel with updated fields
  UserModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? phone,
    String? accountType,
    String? status,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? profileImagePath,
    String? idImagePath,
    String? documentImagePath,
    String? businessLocation,
    double? businessLatitude,
    double? businessLongitude,
    String? businessType,
    String? customerLocation,
    double? customerLatitude,
    double? customerLongitude,
    DateTime? lastLocationChangeAt,
    String? fcmToken,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      accountType: accountType ?? this.accountType,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      profileImagePath: profileImagePath ?? this.profileImagePath,
      idImagePath: idImagePath ?? this.idImagePath,
      documentImagePath: documentImagePath ?? this.documentImagePath,
      businessLocation: businessLocation ?? this.businessLocation,
      businessLatitude: businessLatitude ?? this.businessLatitude,
      businessLongitude: businessLongitude ?? this.businessLongitude,
      businessType: businessType ?? this.businessType,
      customerLocation: customerLocation ?? this.customerLocation,
      customerLatitude: customerLatitude ?? this.customerLatitude,
      customerLongitude: customerLongitude ?? this.customerLongitude,
      lastLocationChangeAt: lastLocationChangeAt ?? this.lastLocationChangeAt,
      fcmToken: fcmToken ?? this.fcmToken,
    );
  }

  @override
  String toString() {
    return 'UserModel(uid: $uid, name: $name, email: $email, phone: $phone, accountType: $accountType, status: $status, createdAt: $createdAt, updatedAt: $updatedAt, idImagePath: $idImagePath, documentImagePath: $documentImagePath, businessLocation: $businessLocation, businessLatitude: $businessLatitude, businessLongitude: $businessLongitude)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is UserModel &&
        other.uid == uid &&
        other.name == name &&
        other.email == email &&
        other.businessType == businessType &&
        other.phone == phone &&
        other.fcmToken == fcmToken &&
        other.accountType == accountType &&
        other.status == status &&
        other.createdAt == createdAt &&
        other.updatedAt == updatedAt &&
        other.profileImagePath == profileImagePath &&
        other.idImagePath == idImagePath &&
        other.documentImagePath == documentImagePath &&
        other.businessLocation == businessLocation &&
        other.businessLatitude == businessLatitude &&
        other.businessLongitude == businessLongitude &&
        other.customerLocation == customerLocation &&
        other.customerLatitude == customerLatitude &&
        other.customerLongitude == customerLongitude &&
        other.lastLocationChangeAt == lastLocationChangeAt;
  }

  @override
  int get hashCode {
    return uid.hashCode ^
        name.hashCode ^
        email.hashCode ^
        phone.hashCode ^
        accountType.hashCode ^
        status.hashCode ^
        fcmToken.hashCode ^
        createdAt.hashCode ^
        updatedAt.hashCode ^
        profileImagePath.hashCode ^
        businessType.hashCode ^
        idImagePath.hashCode ^
        documentImagePath.hashCode ^
        businessLocation.hashCode ^
        businessLatitude.hashCode ^
        businessLongitude.hashCode ^
        customerLocation.hashCode ^
        customerLatitude.hashCode ^
        customerLongitude.hashCode ^
        lastLocationChangeAt.hashCode;
  }

  // Helper method to parse DateTime from either Timestamp or String
  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    } else if (value is String) {
      return DateTime.parse(value);
    } else {
      throw ArgumentError('Invalid date format: $value');
    }
  }
}

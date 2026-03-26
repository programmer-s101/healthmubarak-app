import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String id;
  final String name;
  final String phone;
  final String email;
  final String address;
  final String role;
  final List<String> activeDevices;
  final String lastLoginDevice;
  final double totalAmount;
  final double amountPaid;
  final double balance;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? settledAt; // when balance first became <= 0

  const UserModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.address,
    required this.role,
    required this.activeDevices,
    required this.lastLoginDevice,
    required this.totalAmount,
    required this.amountPaid,
    required this.balance,
    this.isActive = true,
    this.createdAt,
    this.settledAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      name: data['name'] ?? '',
      phone: data['phone'] ?? '',
      email: data['email'] ?? '',
      address: data['address'] ?? '',
      role: data['role'] ?? 'user',
      activeDevices: List<String>.from(data['activeDevices'] ?? []),
      lastLoginDevice: data['lastLoginDevice'] ?? '',
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      amountPaid: (data['amountPaid'] ?? 0).toDouble(),
      balance: (data['balance'] ?? 0).toDouble(),
      isActive: data['isActive'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      settledAt: (data['settledAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'phone': phone,
    'email': email,
    'address': address,
    'role': role,
    'activeDevices': activeDevices,
    'lastLoginDevice': lastLoginDevice,
    'totalAmount': totalAmount,
    'amountPaid': amountPaid,
    'balance': balance,
    'isActive': isActive,
    'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    'settledAt': settledAt != null ? Timestamp.fromDate(settledAt!) : null,
  };

  UserModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? email,
    String? address,
    String? role,
    List<String>? activeDevices,
    String? lastLoginDevice,
    double? totalAmount,
    double? amountPaid,
    double? balance,
    bool? isActive,
    DateTime? createdAt,
    DateTime? settledAt,
  }) => UserModel(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    email: email ?? this.email,
    address: address ?? this.address,
    role: role ?? this.role,
    activeDevices: activeDevices ?? this.activeDevices,
    lastLoginDevice: lastLoginDevice ?? this.lastLoginDevice,
    totalAmount: totalAmount ?? this.totalAmount,
    amountPaid: amountPaid ?? this.amountPaid,
    balance: balance ?? this.balance,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    settledAt: settledAt ?? this.settledAt,
  );
}

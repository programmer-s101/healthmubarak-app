import 'package:cloud_firestore/cloud_firestore.dart';

class DeliveryBoyModel {
  final String id;
  final String name;
  final String phone;
  final String activeDeviceId;
  final String status; // 'active' | 'loggedIn' | 'inactive'
  final DateTime? createdAt;

  const DeliveryBoyModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.activeDeviceId,
    required this.status,
    this.createdAt,
  });

  factory DeliveryBoyModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return DeliveryBoyModel(
      id: doc.id,
      name: d['name'] ?? '',
      phone: d['phone'] ?? '',
      activeDeviceId: d['activeDeviceId'] ?? '',
      status: d['status'] ?? 'active',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'phone': phone,
    'activeDeviceId': activeDeviceId,
    'status': status,
    'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
  };

  DeliveryBoyModel copyWith({
    String? id,
    String? name,
    String? phone,
    String? activeDeviceId,
    String? status,
  }) => DeliveryBoyModel(
    id: id ?? this.id,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    activeDeviceId: activeDeviceId ?? this.activeDeviceId,
    status: status ?? this.status,
    createdAt: createdAt,
  );
}

class RouteModel {
  final String id;
  final String name;
  final DateTime? createdAt;

  const RouteModel({
    required this.id,
    required this.name,
    this.createdAt,
  });

  factory RouteModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return RouteModel(
      id: doc.id,
      name: d['name'] ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
  };
}

class PaymentRecordModel {
  final String id;
  final String userId;
  final double amount;
  final DateTime confirmedAt;
  final DateTime? revertedAt;

  const PaymentRecordModel({
    required this.id,
    required this.userId,
    required this.amount,
    required this.confirmedAt,
    this.revertedAt,
  });

  factory PaymentRecordModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return PaymentRecordModel(
      id: doc.id,
      userId: d['userId'] ?? '',
      amount: (d['amount'] ?? 0).toDouble(),
      confirmedAt: (d['confirmedAt'] as Timestamp).toDate(),
      revertedAt: (d['revertedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'amount': amount,
    'confirmedAt': Timestamp.fromDate(confirmedAt),
    'revertedAt': revertedAt != null ? Timestamp.fromDate(revertedAt!) : null,
  };
}

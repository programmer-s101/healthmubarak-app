import 'package:cloud_firestore/cloud_firestore.dart';

class OrderItemModel {
  final String itemId;
  final String name;
  final double quantity;
  final String unit;
  final double basePrice;
  final double baseQuantity;
  final double price; // calculated: (qty / baseQty) * basePrice

  const OrderItemModel({
    required this.itemId,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.basePrice,
    required this.baseQuantity,
    required this.price,
  });

  factory OrderItemModel.fromMap(Map<String, dynamic> m) => OrderItemModel(
    itemId: m['itemId'] ?? '',
    name: m['name'] ?? m['itemName'] ?? '',
    quantity: (m['quantity'] ?? 0).toDouble(),
    unit: m['unit'] ?? '',
    basePrice: (m['basePrice'] ?? 0).toDouble(),
    baseQuantity: (m['baseQuantity'] ?? 1).toDouble(),
    price: (m['price'] ?? 0).toDouble(),
  );

  Map<String, dynamic> toMap() => {
    'itemId': itemId,
    'name': name,
    'quantity': quantity,
    'unit': unit,
    'basePrice': basePrice,
    'baseQuantity': baseQuantity,
    'price': price,
  };

  String get displayQty {
    final q = quantity % 1 == 0 ? quantity.toInt().toString() : quantity.toString();
    return '$q $unit';
  }
}

class OrderModel {
  final String id;
  final String userId;
  final String userName;
  final String userPhone;
  final String userAddress;
  final String userEmail;
  final List<OrderItemModel> items;
  final double totalAmount;
  final String status;      // 'pending' | 'completed'
  final String createdBy;   // 'user' | 'admin'
  final String? notes;
  final DateTime? createdAt;
  final DateTime? completedAt;

  const OrderModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userPhone,
    this.userAddress = '',
    this.userEmail = '',
    required this.items,
    required this.totalAmount,
    this.status = 'pending',
    this.createdBy = 'user',
    this.notes,
    this.createdAt,
    this.completedAt,
  });

  bool get isPending => status == 'pending';
  bool get isCompleted => status == 'completed';

  String get itemsSummary => items.map((i) => i.name).join(', ');

  factory OrderModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    final rawItems = (d['items'] as List<dynamic>?) ?? [];
    return OrderModel(
      id: doc.id,
      userId: d['userId'] ?? '',
      userName: d['userName'] ?? '',
      userPhone: d['userPhone'] ?? '',
      userAddress: d['userAddress'] ?? '',
      userEmail: d['userEmail'] ?? '',
      items: rawItems.map((e) => OrderItemModel.fromMap(e as Map<String, dynamic>)).toList(),
      totalAmount: (d['totalAmount'] ?? 0).toDouble(),
      status: d['status'] ?? 'pending',
      createdBy: d['createdBy'] ?? 'user',
      notes: d['notes'] ?? d['note'],
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
      completedAt: (d['completedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'userName': userName,
    'userPhone': userPhone,
    'userAddress': userAddress,
    'userEmail': userEmail,
    'items': items.map((i) => i.toMap()).toList(),
    'totalAmount': totalAmount,
    'status': status,
    'createdBy': createdBy,
    'notes': notes,
    'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    'completedAt': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
  };

  OrderModel copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userPhone,
    String? userAddress,
    String? userEmail,
    List<OrderItemModel>? items,
    double? totalAmount,
    String? status,
    String? createdBy,
    String? notes,
    DateTime? createdAt,
    DateTime? completedAt,
  }) => OrderModel(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    userName: userName ?? this.userName,
    userPhone: userPhone ?? this.userPhone,
    userAddress: userAddress ?? this.userAddress,
    userEmail: userEmail ?? this.userEmail,
    items: items ?? this.items,
    totalAmount: totalAmount ?? this.totalAmount,
    status: status ?? this.status,
    createdBy: createdBy ?? this.createdBy,
    notes: notes ?? this.notes,
    createdAt: createdAt ?? this.createdAt,
    completedAt: completedAt ?? this.completedAt,
  );
}

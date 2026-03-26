import 'package:cloud_firestore/cloud_firestore.dart';

class SubscriptionModel {
  final String id;
  final String userId;
  final String userName;
  final String userPhone;
  final String itemId;
  final String itemName;
  final double quantity;
  final String unit;
  final String route;
  final String routeId;
  final DateTime startingDate;
  final bool isActive;

  const SubscriptionModel({
    required this.id,
    required this.userId,
    required this.userName,
    required this.userPhone,
    required this.itemId,
    required this.itemName,
    required this.quantity,
    required this.unit,
    required this.route,
    required this.routeId,
    required this.startingDate,
    required this.isActive,
  });

  factory SubscriptionModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return SubscriptionModel(
      id: doc.id,
      userId: d['userId'] ?? '',
      userName: d['userName'] ?? '',
      userPhone: d['userPhone'] ?? '',
      itemId: d['itemId'] ?? '',
      itemName: d['itemName'] ?? '',
      quantity: (d['quantity'] ?? 0).toDouble(),
      unit: d['unit'] ?? '',
      route: d['route'] ?? '',
      routeId: d['routeId'] ?? '',
      startingDate: (d['startingDate'] as Timestamp).toDate(),
      isActive: d['isActive'] ?? true,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'userId': userId,
    'userName': userName,
    'userPhone': userPhone,
    'itemId': itemId,
    'itemName': itemName,
    'quantity': quantity,
    'unit': unit,
    'route': route,
    'routeId': routeId,
    'startingDate': Timestamp.fromDate(startingDate),
    'isActive': isActive,
  };
}

class SubscriptionEntryModel {
  final String id;
  final String subscriptionId;
  final String userId;
  final String userName;
  final String itemId;
  final String itemName;
  final double quantity;
  final String unit;
  final String route;
  final String routeId;
  final DateTime date;
  final String deliveryBoyId;
  final String deliveryBoyName;
  final DateTime? savedAt;

  const SubscriptionEntryModel({
    required this.id,
    required this.subscriptionId,
    required this.userId,
    required this.userName,
    required this.itemId,
    required this.itemName,
    required this.quantity,
    required this.unit,
    required this.route,
    required this.routeId,
    required this.date,
    required this.deliveryBoyId,
    required this.deliveryBoyName,
    this.savedAt,
  });

  factory SubscriptionEntryModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return SubscriptionEntryModel(
      id: doc.id,
      subscriptionId: d['subscriptionId'] ?? '',
      userId: d['userId'] ?? '',
      userName: d['userName'] ?? '',
      itemId: d['itemId'] ?? '',
      itemName: d['itemName'] ?? '',
      quantity: (d['quantity'] ?? 0).toDouble(),
      unit: d['unit'] ?? '',
      route: d['route'] ?? '',
      routeId: d['routeId'] ?? '',
      date: (d['date'] as Timestamp).toDate(),
      deliveryBoyId: d['deliveryBoyId'] ?? '',
      deliveryBoyName: d['deliveryBoyName'] ?? '',
      savedAt: (d['savedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'subscriptionId': subscriptionId,
    'userId': userId,
    'userName': userName,
    'itemId': itemId,
    'itemName': itemName,
    'quantity': quantity,
    'unit': unit,
    'route': route,
    'routeId': routeId,
    'date': Timestamp.fromDate(date),
    'deliveryBoyId': deliveryBoyId,
    'deliveryBoyName': deliveryBoyName,
    'savedAt': savedAt != null ? Timestamp.fromDate(savedAt!) : FieldValue.serverTimestamp(),
  };

  SubscriptionEntryModel copyWith({double? quantity, DateTime? savedAt}) =>
      SubscriptionEntryModel(
        id: id,
        subscriptionId: subscriptionId,
        userId: userId,
        userName: userName,
        itemId: itemId,
        itemName: itemName,
        quantity: quantity ?? this.quantity,
        unit: unit,
        route: route,
        routeId: routeId,
        date: date,
        deliveryBoyId: deliveryBoyId,
        deliveryBoyName: deliveryBoyName,
        savedAt: savedAt ?? this.savedAt,
      );
}

import 'package:cloud_firestore/cloud_firestore.dart';

class ItemModel {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final String unit;         // Kg, L, Piece, Tray
  final double basePrice;
  final double baseQuantity;
  final bool isQuantityEditable;
  final double minQuantity;
  final double maxQuantity;
  final double stepSize;
  final bool isVisible;
  final DateTime? createdAt;

  const ItemModel({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.unit,
    required this.basePrice,
    required this.baseQuantity,
    required this.isQuantityEditable,
    required this.minQuantity,
    required this.maxQuantity,
    required this.stepSize,
    required this.isVisible,
    this.createdAt,
  });

  /// Pricing formula: (qty ÷ baseQty) × basePrice
  double priceForQuantity(double qty) => (qty / baseQuantity) * basePrice;

  factory ItemModel.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ItemModel(
      id: doc.id,
      name: d['name'] ?? '',
      description: d['description'] ?? '',
      imageUrl: d['imageUrl'] ?? '',
      unit: d['unit'] ?? 'Kg',
      basePrice: (d['basePrice'] ?? 0).toDouble(),
      baseQuantity: (d['baseQuantity'] ?? 1).toDouble(),
      isQuantityEditable: d['isQuantityEditable'] ?? true,
      minQuantity: (d['minQuantity'] ?? 0.1).toDouble(),
      maxQuantity: (d['maxQuantity'] ?? 10).toDouble(),
      stepSize: (d['stepSize'] ?? 0.1).toDouble(),
      isVisible: d['isVisible'] ?? true,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'description': description,
    'imageUrl': imageUrl,
    'unit': unit,
    'basePrice': basePrice,
    'baseQuantity': baseQuantity,
    'isQuantityEditable': isQuantityEditable,
    'minQuantity': minQuantity,
    'maxQuantity': maxQuantity,
    'stepSize': stepSize,
    'isVisible': isVisible,
    'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
  };

  ItemModel copyWith({
    String? id,
    String? name,
    String? description,
    String? imageUrl,
    String? unit,
    double? basePrice,
    double? baseQuantity,
    bool? isQuantityEditable,
    double? minQuantity,
    double? maxQuantity,
    double? stepSize,
    bool? isVisible,
    DateTime? createdAt,
  }) => ItemModel(
    id: id ?? this.id,
    name: name ?? this.name,
    description: description ?? this.description,
    imageUrl: imageUrl ?? this.imageUrl,
    unit: unit ?? this.unit,
    basePrice: basePrice ?? this.basePrice,
    baseQuantity: baseQuantity ?? this.baseQuantity,
    isQuantityEditable: isQuantityEditable ?? this.isQuantityEditable,
    minQuantity: minQuantity ?? this.minQuantity,
    maxQuantity: maxQuantity ?? this.maxQuantity,
    stepSize: stepSize ?? this.stepSize,
    isVisible: isVisible ?? this.isVisible,
    createdAt: createdAt ?? this.createdAt,
  );
}

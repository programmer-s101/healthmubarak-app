import 'package:healthmubarak/core/models/item_model.dart';

class CartItemModel {
  final ItemModel item;
  final double quantity;

  const CartItemModel({
    required this.item,
    required this.quantity,
  });

  double get totalPrice => item.priceForQuantity(quantity);

  String get displayQty {
    final q = quantity % 1 == 0
        ? quantity.toInt().toString()
        : quantity.toStringAsFixed(1);
    return '$q ${item.unit}';
  }

  CartItemModel copyWith({double? quantity}) => CartItemModel(
        item: item,
        quantity: quantity ?? this.quantity,
      );
}

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:healthmubarak/core/constants/app_constants.dart';
import 'package:healthmubarak/core/models/models.dart';
import 'package:healthmubarak/core/providers/core_providers.dart';
import 'package:healthmubarak/features/auth/presentation/auth_provider.dart';

class CartState {
  final Map<String, CartItemModel> items; // itemId -> CartItemModel
  final bool isLoading;

  CartState({
    required this.items,
    this.isLoading = false,
  });

  CartState copyWith({
    Map<String, CartItemModel>? items,
    bool? isLoading,
  }) =>
      CartState(
        items: items ?? this.items,
        isLoading: isLoading ?? this.isLoading,
      );

  double get totalPrice {
    return items.values.fold(0.0, (sum, ci) => sum + ci.totalPrice);
  }

  int get totalItems => items.length;
}

class CartNotifier extends StateNotifier<CartState> {
  final Ref _ref;

  CartNotifier(this._ref) : super(CartState(items: {}));

  void addItem(ItemModel item) {
    final current = Map<String, CartItemModel>.from(state.items);
    if (current.containsKey(item.id)) {
      // Increment by step size, up to max
      final existing = current[item.id]!;
      if (item.isQuantityEditable) {
        final newQty = existing.quantity + item.stepSize;
        if (newQty <= item.maxQuantity) {
          current[item.id] = existing.copyWith(quantity: newQty);
        }
      }
    } else {
      // Add new
      current[item.id] = CartItemModel(
        item: item,
        quantity:
            item.isQuantityEditable ? item.minQuantity : item.baseQuantity,
      );
    }
    state = state.copyWith(items: current);
  }

  void removeItem(String itemId) {
    final current = Map<String, CartItemModel>.from(state.items);
    current.remove(itemId);
    state = state.copyWith(items: current);
  }

  void updateQuantity(String itemId, double newQty) {
    final current = Map<String, CartItemModel>.from(state.items);
    final ci = current[itemId];
    if (ci == null) return;

    if (newQty < ci.item.minQuantity) {
      current.remove(itemId);
    } else if (newQty <= ci.item.maxQuantity) {
      current[itemId] = ci.copyWith(quantity: newQty);
    }
    state = state.copyWith(items: current);
  }

  void clearCart() {
    state = state.copyWith(items: {});
  }

  // Place order for current user OR an overridden userId (used by Admin "Create Order on Behalf")
  Future<bool> placeOrder({String? overrideUserId}) async {
    if (state.items.isEmpty) return false;
    state = state.copyWith(isLoading: true);

    try {
      final fb = _ref.read(firebaseServiceProvider);

      // Determine user
      UserModel? targetUser;
      if (overrideUserId != null) {
        targetUser = await fb.getUserById(overrideUserId);
      } else {
        targetUser = _ref.read(authProvider).user;
      }

      if (targetUser == null) throw Exception('User not found');

      final orderId = const Uuid().v4();
      final orderItems = state.items.values
          .map((ci) => OrderItemModel(
                itemId: ci.item.id,
                name: ci.item.name,
                quantity: ci.quantity,
                unit: ci.item.unit,
                basePrice: ci.item.basePrice,
                baseQuantity: ci.item.baseQuantity,
                price: ci.totalPrice,
              ))
          .toList();

      final order = OrderModel(
        id: orderId,
        userId: targetUser.id,
        userName: targetUser.name,
        userPhone: targetUser.phone,
        items: orderItems,
        totalAmount: state.totalPrice,
        status: AppConstants.orderPending,
      );

      // Write order
      await fb.db
          .collection(AppConstants.colOrders)
          .doc(orderId)
          .set(order.toFirestore());

      // Update user balance (balance decreases because they owe money)
      await fb.db.collection(AppConstants.colUsers).doc(targetUser.id).update({
        'totalAmount': targetUser.totalAmount + state.totalPrice,
        'balance': targetUser.balance - state.totalPrice,
      });

      // Clear cart
      state = CartState(items: {});
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false);
      return false;
    }
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  return CartNotifier(ref);
});

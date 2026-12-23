import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/cart_service.dart';

class CartProvider extends ChangeNotifier {
  Map<String, dynamic> cartData = <String, dynamic>{};

  bool isLoading = false;

  String errorMessage = '';

  Set<String> updatingItemSet = <String>{};

  Future<void> _mutationQueue = Future<void>.value();

  int _loadRequestId = 0;

  List<Map<String, dynamic>> get itemArray {
    dynamic value = cartData['itemArray'];

    if (value is! List) {
      return <Map<String, dynamic>>[];
    }

    return value.whereType<Map<String, dynamic>>().toList();
  }

  num get totalPrice {
    dynamic value = cartData['totalPrice'];

    return value is num ? value : 0;
  }

  int get totalQuantity {
    dynamic value = cartData['totalQuantity'];

    if (value is num) {
      return value.toInt();
    }

    int total = 0;

    for (Map<String, dynamic> item in itemArray) {
      dynamic quantity = item['quantity'];

      if (quantity is num) {
        total += quantity.toInt();
      }
    }

    return total;
  }

  String getItemKey(Map<String, dynamic> item) {
    return '${item['productId']}_${item['size']}';
  }

  Future<void> loadCart() async {
    int requestId = ++_loadRequestId;

    isLoading = true;
    errorMessage = '';
    notifyListeners();

    try {
      await _mutationQueue;

      Map<String, dynamic> latestCartData = await CartService.getCart();

      if (requestId == _loadRequestId) {
        cartData = latestCartData;
      }
    } catch (error) {
      if (requestId == _loadRequestId) {
        errorMessage = error.toString().replaceFirst('Exception: ', '');
      }
    } finally {
      if (requestId == _loadRequestId) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> _runCartMutation({
    required String itemKey,
    required Future<Map<String, dynamic>> Function() operation,
  }) async {
    if (updatingItemSet.contains(itemKey)) {
      return;
    }

    _loadRequestId++;

    updatingItemSet.add(itemKey);
    notifyListeners();

    Completer<void> completer = Completer<void>();
    Future<void> previousMutation = _mutationQueue;

    _mutationQueue = completer.future;

    try {
      await previousMutation;

      cartData = await operation();

      errorMessage = '';
    } catch (error) {
      errorMessage = error.toString().replaceFirst('Exception: ', '');
      rethrow;
    } finally {
      updatingItemSet.remove(itemKey);
      completer.complete();
      notifyListeners();
    }
  }

  Future<void> addToCart({
    required String productId,
    required String size,
    required int quantity,
  }) async {
    await _runCartMutation(
      itemKey: '${productId}_$size',
      operation: () async {
        return await CartService.addToCart(
          productId: productId,
          size: size,
          quantity: quantity,
        );
      },
    );
  }

  Future<void> updateCartItem({
    required String productId,
    required String size,
    required int quantity,
  }) async {
    await _runCartMutation(
      itemKey: '${productId}_$size',
      operation: () async {
        return await CartService.updateCartItem(
          productId: productId,
          size: size,
          quantity: quantity,
        );
      },
    );
  }

  Future<void> removeFromCart({
    required String productId,
    required String size,
  }) async {
    await _runCartMutation(
      itemKey: '${productId}_$size',
      operation: () async {
        return await CartService.removeFromCart(
          productId: productId,
          size: size,
        );
      },
    );
  }
}

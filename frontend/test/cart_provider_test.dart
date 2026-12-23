import 'package:flutter_test/flutter_test.dart';
import 'package:shopping_mart_frontend/providers/cart_provider.dart';

void main() {
  group('CartProvider', () {
    test('starts with an empty cart', () {
      CartProvider cartProvider = CartProvider();

      expect(cartProvider.itemArray, isEmpty);
      expect(cartProvider.totalPrice, 0);
      expect(cartProvider.totalQuantity, 0);
      expect(cartProvider.isLoading, false);
      expect(cartProvider.errorMessage, '');
    });

    test('returns cart items and totals', () {
      CartProvider cartProvider = CartProvider();

      cartProvider.cartData = <String, dynamic>{
        'itemArray': <Map<String, dynamic>>[
          <String, dynamic>{
            'productId': 'product_1',
            'size': 'M',
            'quantity': 2,
          },
        ],
        'totalPrice': 1500,
        'totalQuantity': 2,
      };

      expect(cartProvider.itemArray.length, 1);
      expect(cartProvider.totalPrice, 1500);
      expect(cartProvider.totalQuantity, 2);
    });

    test('calculates quantity when server total is missing', () {
      CartProvider cartProvider = CartProvider();

      cartProvider.cartData = <String, dynamic>{
        'itemArray': <Map<String, dynamic>>[
          <String, dynamic>{'quantity': 2},
          <String, dynamic>{'quantity': 3},
        ],
      };

      expect(cartProvider.totalQuantity, 5);
    });

    test('handles invalid cart item data', () {
      CartProvider cartProvider = CartProvider();

      cartProvider.cartData = <String, dynamic>{
        'itemArray': 'invalid',
      };

      expect(cartProvider.itemArray, isEmpty);
    });

    test('creates a unique key from product and size', () {
      CartProvider cartProvider = CartProvider();

      String itemKey = cartProvider.getItemKey(
        <String, dynamic>{
          'productId': 'product_1',
          'size': 'XL',
        },
      );

      expect(itemKey, 'product_1_XL');
    });
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:shopping_mart_frontend/providers/wishlist_provider.dart';

void main() {
  group('WishlistProvider', () {
    test('starts with an empty wishlist', () {
      WishlistProvider wishlistProvider = WishlistProvider();

      expect(wishlistProvider.itemArray, isEmpty);
      expect(wishlistProvider.isLoading, isTrue);
      expect(wishlistProvider.errorMessage, isEmpty);
      expect(wishlistProvider.updatingKeySet, isEmpty);
      expect(wishlistProvider.wishlistKeySet, isEmpty);
    });

    test('creates a wishlist key from product ID and size', () {
      WishlistProvider wishlistProvider = WishlistProvider();

      String itemKey = wishlistProvider.getWishlistKey(<String, dynamic>{
        'productId': 'product_1',
        'size': 'XL',
      });

      expect(itemKey, 'product_1|XL');
    });

    test('creates unique keys for wishlist items', () {
      WishlistProvider wishlistProvider = WishlistProvider();

      wishlistProvider.itemArray = <Map<String, dynamic>>[
        <String, dynamic>{'productId': 'product_1', 'size': 'XL'},
        <String, dynamic>{'productId': 'product_1', 'size': 'XL'},
        <String, dynamic>{'productId': 'product_1', 'size': 'L'},
        <String, dynamic>{'productId': 'product_2', 'size': 'M'},
      ];

      expect(wishlistProvider.wishlistKeySet, <String>{
        'product_1|XL',
        'product_1|L',
        'product_2|M',
      });
    });

    test('uses empty values when product ID or size is missing', () {
      WishlistProvider wishlistProvider = WishlistProvider();

      String itemKey = wishlistProvider.getWishlistKey(<String, dynamic>{});

      expect(itemKey, '|');
    });
  });
}

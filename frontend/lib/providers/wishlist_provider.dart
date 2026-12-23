import 'package:flutter/foundation.dart';

import '../services/cart_service.dart';
import '../services/wishlist_service.dart';

class WishlistProvider extends ChangeNotifier {
  List<Map<String, dynamic>> itemArray = <Map<String, dynamic>>[];

  bool isLoading = true;

  String errorMessage = '';

  Set<String> updatingKeySet = <String>{};

  int _loadRequestId = 0;

  Set<String> get wishlistKeySet {
    Set<String> keySet = <String>{};

    for (Map<String, dynamic> item in itemArray) {
      keySet.add(getWishlistKey(item));
    }

    return keySet;
  }

  String getWishlistKey(Map<String, dynamic> item) {
    String productId = (item['productId'] ?? '').toString();
    String size = (item['size'] ?? '').toString();

    return '$productId|$size';
  }

  Future<void> loadWishlist() async {
    int requestId = ++_loadRequestId;

    if (itemArray.isEmpty) {
      isLoading = true;
    }

    errorMessage = '';
    notifyListeners();

    try {
      Map<String, dynamic> cartData = await CartService.getCart();
      dynamic rawWishlistArray = cartData['wishlistArray'];

      List<Map<String, dynamic>> newWishlistArray = <Map<String, dynamic>>[];

      if (rawWishlistArray is List) {
        for (dynamic item in rawWishlistArray) {
          if (item is Map<String, dynamic>) {
            newWishlistArray.add(item);
          }
        }
      }

      if (requestId == _loadRequestId) {
        itemArray = newWishlistArray;
      }
    } catch (error) {
      if (requestId == _loadRequestId) {
        errorMessage = 'Could not load your wishlist.';
      }
    } finally {
      if (requestId == _loadRequestId) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> addToWishlist({
    required String productId,
    required String size,
  }) async {
    String itemKey = '$productId|$size';

    if (productId.isEmpty || size.isEmpty || updatingKeySet.contains(itemKey)) {
      return;
    }

    _loadRequestId++;
    updatingKeySet.add(itemKey);
    notifyListeners();

    try {
      await WishlistService.addToWishlist(productId: productId, size: size);

      await loadWishlist();
    } catch (error) {
      rethrow;
    } finally {
      updatingKeySet.remove(itemKey);
      notifyListeners();
    }
  }

  Future<void> removeProductFromWishlist(String productId) async {
    if (productId.isEmpty) {
      return;
    }

    List<Map<String, dynamic>> savedItemArray = itemArray.where((
      Map<String, dynamic> item,
    ) {
      return (item['productId'] ?? '').toString() == productId;
    }).toList();

    if (savedItemArray.isEmpty) {
      return;
    }

    Set<String> itemKeySet = <String>{};

    for (Map<String, dynamic> item in savedItemArray) {
      String itemKey = getWishlistKey(item);

      if (updatingKeySet.contains(itemKey)) {
        return;
      }

      itemKeySet.add(itemKey);
    }

    _loadRequestId++;
    updatingKeySet.addAll(itemKeySet);
    notifyListeners();

    try {
      for (Map<String, dynamic> item in savedItemArray) {
        await WishlistService.removeFromWishlist(
          productId: productId,
          size: (item['size'] ?? '').toString(),
        );
      }

      await loadWishlist();
    } catch (error) {
      await loadWishlist();
      rethrow;
    } finally {
      updatingKeySet.removeAll(itemKeySet);
      notifyListeners();
    }
  }

  Future<void> removeWishlistItem({
    required String productId,
    required String size,
  }) async {
    String itemKey = '$productId|$size';

    if (productId.isEmpty || size.isEmpty || updatingKeySet.contains(itemKey)) {
      return;
    }

    _loadRequestId++;
    updatingKeySet.add(itemKey);
    notifyListeners();

    try {
      await WishlistService.removeFromWishlist(
        productId: productId,
        size: size,
      );

      await loadWishlist();
    } catch (error) {
      await loadWishlist();
      rethrow;
    } finally {
      updatingKeySet.remove(itemKey);
      notifyListeners();
    }
  }

  Future<void> moveWishlistItemToCart({
    required String productId,
    required String size,
    required int quantity,
  }) async {
    String itemKey = '$productId|$size';

    if (productId.isEmpty || size.isEmpty || updatingKeySet.contains(itemKey)) {
      return;
    }

    _loadRequestId++;
    updatingKeySet.add(itemKey);
    notifyListeners();

    try {
      await WishlistService.moveWishlistToCart(
        productId: productId,
        size: size,
        quantity: quantity,
      );

      await loadWishlist();
    } catch (error) {
      rethrow;
    } finally {
      updatingKeySet.remove(itemKey);
      notifyListeners();
    }
  }
}

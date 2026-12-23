
// ignore_for_file: prefer_final_locals

import 'api_client.dart';

class WishlistService {
  static Future<Map<String, dynamic>> addToWishlist({
    required String productId,
    required String size,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'add_to_wishlist',
      body: <String, dynamic>{
        'wishlistItem': <String, dynamic>{
          'productId': productId,
          'size': size,
        },
      },
      requiresAuthentication: true,
    );

    dynamic wishlistData = responseData['data'];

    if (wishlistData is! Map<String, dynamic>) {
      throw Exception('Invalid wishlist data received from server');
    }

    return wishlistData;
  }

  static Future<Map<String, dynamic>> removeFromWishlist({
    required String productId,
    required String size,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'remove_from_wishlist',
      body: <String, dynamic>{
        'wishlistItem': <String, dynamic>{
          'productId': productId,
          'size': size,
        },
      },
      requiresAuthentication: true,
    );

    dynamic wishlistData = responseData['data'];

    if (wishlistData is! Map<String, dynamic>) {
      throw Exception('Invalid wishlist data received from server');
    }

    return wishlistData;
  }

  static Future<Map<String, dynamic>> moveWishlistToCart({
    required String productId,
    required String size,
    required int quantity,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'move_wishlist_to_cart',
      body: <String, dynamic>{
        'wishlistMove': <String, dynamic>{
          'productId': productId,
          'size': size,
          'quantity': quantity,
        },
      },
      requiresAuthentication: true,
    );

    dynamic cartData = responseData['data'];

    if (cartData is! Map<String, dynamic>) {
      throw Exception('Invalid cart data received from server');
    }

    return cartData;
  }
}


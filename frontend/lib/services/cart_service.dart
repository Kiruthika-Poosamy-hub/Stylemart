
// ignore_for_file: prefer_final_locals

import 'api_client.dart';

class CartService {
  static Future<Map<String, dynamic>> getCart() async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'get_cart',
      body: <String, dynamic>{},
      requiresAuthentication: true,
    );

    dynamic cartData = responseData['data'];

    if (cartData is! Map<String, dynamic>) {
      throw Exception('Invalid cart data received from server');
    }

    return cartData;
  }

  static Future<Map<String, dynamic>> addToCart({
    required String productId,
    required String size,
    required int quantity,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'add_to_cart',
      body: <String, dynamic>{
        'cartItem': <String, dynamic>{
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

  static Future<Map<String, dynamic>> updateCartItem({
    required String productId,
    required String size,
    required int quantity,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'update_cart_item',
      body: <String, dynamic>{
        'cartItem': <String, dynamic>{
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

  static Future<Map<String, dynamic>> removeFromCart({
    required String productId,
    required String size,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'remove_from_cart',
      body: <String, dynamic>{
        'cartItem': <String, dynamic>{
          'productId': productId,
          'size': size,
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

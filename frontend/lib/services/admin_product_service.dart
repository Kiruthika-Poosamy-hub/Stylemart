// ignore_for_file: prefer_final_locals

import 'api_client.dart';

class AdminProductService {
  static Future<Map<String, dynamic>> createProduct({
    required Map<String, dynamic> product,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'create_product',
      body: <String, dynamic>{'product': product},
      requiresAuthentication: true,
    );

    dynamic productData = responseData['data'];

    if (productData is! Map<String, dynamic>) {
      throw Exception('Invalid product data received from server');
    }

    return productData;
  }

  static Future<Map<String, dynamic>> updateProduct({
    required String productId,
    required Map<String, dynamic> updateData,
    int? expectedStockVersion,
  }) async {
    Map<String, dynamic> productUpdate = <String, dynamic>{
      'productId': productId,
      'updateData': updateData,
    };

    if (expectedStockVersion != null) {
      productUpdate['expectedStockVersion'] = expectedStockVersion;
    }

    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'update_product',
      body: <String, dynamic>{'productUpdate': productUpdate},
      requiresAuthentication: true,
    );

    dynamic productData = responseData['data'];

    if (productData is! Map<String, dynamic>) {
      throw Exception('Invalid product data received from server');
    }

    return productData;
  }

  static Future<void> deleteProduct({required String productId}) async {
    await ApiClient.post(
      endpoint: 'delete_product',
      body: <String, dynamic>{
        'productQuery': <String, dynamic>{'productId': productId},
      },
      requiresAuthentication: true,
    );
  }

  static Future<void> reorderProductArray({
    required List<String> productIdArray,
  }) async {
    await ApiClient.post(
      endpoint: 'reorder_product_array',
      body: <String, dynamic>{'productIdArray': productIdArray},
      requiresAuthentication: true,
    );
  }
}

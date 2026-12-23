// ignore_for_file: prefer_final_locals, prefer_final_in_for_each

import 'api_client.dart';

class ProductService {
  static Future<List<Map<String, dynamic>>> getProductArray({
    String? gender,
    String? category,
  }) async {
    Map<String, dynamic> filter = <String, dynamic>{};

    if (gender != null && gender.trim().isNotEmpty) {
      filter['gender'] = gender.trim().toLowerCase();
    }

    if (category != null && category.trim().isNotEmpty) {
      filter['category'] = category.trim().toLowerCase();
    }

    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'get_product_array',
      body: <String, dynamic>{'filter': filter},
    );

    dynamic productData = responseData['data'];

    if (productData is! List) {
      return <Map<String, dynamic>>[];
    }

    List<Map<String, dynamic>> productArray = <Map<String, dynamic>>[];

    for (dynamic productItem in productData) {
      if (productItem is Map<String, dynamic>) {
        productArray.add(productItem);
      }
    }

    return productArray;
  }

  static Future<Map<String, dynamic>> getProductPage({
    String? gender,
    String? category,
    String? searchKeyword,
    String? priceRange,
    int page = 1,
    int pageSize = 20,
  }) async {
    Map<String, dynamic> filter = <String, dynamic>{};

    if (gender != null && gender.trim().isNotEmpty) {
      filter['gender'] = gender.trim().toLowerCase();
    }

    if (category != null && category.trim().isNotEmpty) {
      filter['category'] = category.trim().toLowerCase();
    }

    if (searchKeyword != null && searchKeyword.trim().isNotEmpty) {
      filter['searchKeyword'] = searchKeyword.trim();
    }

    if (priceRange != null && priceRange.trim().isNotEmpty) {
      filter['priceRange'] = priceRange.trim();
    }

    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'get_product_page',
      body: <String, dynamic>{
        'page': page,
        'pageSize': pageSize,
        'filter': filter,
      },
    );

    dynamic productData = responseData['data'];
    dynamic paginationResponse = responseData['pagination'];

    List<Map<String, dynamic>> productArray = <Map<String, dynamic>>[];

    if (productData is List) {
      for (dynamic productItem in productData) {
        if (productItem is Map<String, dynamic>) {
          productArray.add(productItem);
        }
      }
    }

    Map<String, dynamic> paginationData = <String, dynamic>{};

    if (paginationResponse is Map<String, dynamic>) {
      paginationData = paginationResponse;
    }

    int totalProducts = 0;
    int currentPage = page;
    int totalPages = 0;

    if (paginationData['totalProducts'] is num) {
      totalProducts = (paginationData['totalProducts'] as num).toInt();
    }

    if (paginationData['currentPage'] is num) {
      currentPage = (paginationData['currentPage'] as num).toInt();
    }

    if (paginationData['totalPages'] is num) {
      totalPages = (paginationData['totalPages'] as num).toInt();
    }

    bool hasMore = paginationData['hasMore'] == true;

    return <String, dynamic>{
      'productArray': productArray,
      'totalProducts': totalProducts,
      'currentPage': currentPage,
      'totalPages': totalPages,
      'hasMore': hasMore,
    };
  }
}

// ignore_for_file: prefer_final_locals

import 'api_client.dart';

class ReviewService {
  static Future<List<Map<String, dynamic>>> getReviewArray({
    required String productId,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'get_product_review_array',
      body: <String, dynamic>{'productId': productId},
    );

    dynamic reviewData = responseData['data'];

    if (reviewData is! List) {
      return <Map<String, dynamic>>[];
    }

    List<Map<String, dynamic>> reviewArray = <Map<String, dynamic>>[];

    for (dynamic reviewItem in reviewData) {
      if (reviewItem is Map<String, dynamic>) {
        reviewArray.add(reviewItem);
      }
    }

    return reviewArray;
  }

  static Future<Map<String, dynamic>> createReview({
    required String productId,
    required int rating,
    required String comment,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'create_review',
      requiresAuthentication: true,
      body: <String, dynamic>{
        'review': <String, dynamic>{
          'productId': productId,
          'rating': rating,
          'comment': comment.trim(),
        },
      },
    );

    dynamic reviewData = responseData['data'];

    if (reviewData is! Map<String, dynamic>) {
      throw Exception('Invalid review response received from server');
    }

    return reviewData;
  }
}

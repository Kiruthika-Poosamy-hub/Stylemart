// ignore_for_file: prefer_final_locals

import 'package:dio/dio.dart';

import '../models/user_session.dart';
import 'api_client.dart';

class UploadService {
  static Future<String> uploadProductPicture({
    required String filePath,
    required String productName,
    required String uploadSessionId,
  }) async {
    String? token = await UserSession.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in as an administrator');
    }

    FormData formData = FormData.fromMap({
      'productName': productName.trim(),
      'uploadSessionId': uploadSessionId,
      'picture': await MultipartFile.fromFile(filePath),
    });

    try {
      Response<dynamic> response = await ApiClient.dio.post(
        '/upload_picture',
        data: formData,
        options: Options(
          headers: <String, String>{'Authorization': 'Bearer $token'},
        ),
      );

      dynamic decodedBody = response.data;

      if (decodedBody is! Map<String, dynamic>) {
        throw Exception('Invalid picture-upload response from server');
      }

      Map<String, dynamic> responseData = decodedBody;

      if ((response.statusCode != 200 && response.statusCode != 201) ||
          responseData['success'] != true) {
        throw Exception(
          'Upload failed. Status: ${response.statusCode}. '
          'Response: ${response.data}',
        );
      }

      dynamic productData = responseData['data'];

      if (productData is! Map<String, dynamic>) {
        throw Exception('Invalid picture data received from server');
      }

      dynamic pictureUrl = productData['pictureUrl'];

      if (pictureUrl is! String || pictureUrl.isEmpty) {
        throw Exception('Picture URL was not returned by the server');
      }

      return pictureUrl;
    } on DioException catch (error) {
      dynamic errorBody = error.response?.data;

      if (errorBody is Map<String, dynamic>) {
        throw Exception(errorBody['message'] ?? 'Picture upload failed');
      }

      throw Exception(error.message ?? 'Unable to upload picture');
    }
  }
}

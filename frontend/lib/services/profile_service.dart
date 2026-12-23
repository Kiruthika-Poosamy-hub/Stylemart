import 'package:dio/dio.dart';
import '../models/user_session.dart';
import 'api_client.dart';

class ProfileService {
  static Future<Map<String, dynamic>> getUserProfile() async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'get_user_profile',
      body: <String, dynamic>{},
      requiresAuthentication: true,
    );

    dynamic profileData = responseData['data'];

    if (profileData is! Map<String, dynamic>) {
      throw Exception('Invalid profile data received from server');
    }

    return profileData;
  }

  static Future<Map<String, dynamic>> updateUserProfile({
    String? userName,
    Map<String, dynamic>? deliveryAddress,
  }) async {
    Map<String, dynamic> profileUpdate = <String, dynamic>{};

    if (userName != null) {
      profileUpdate['userName'] = userName.trim();
    }

    if (deliveryAddress != null) {
      profileUpdate['deliveryAddress'] = deliveryAddress;
    }

    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'update_user_profile',
      body: <String, dynamic>{'profileUpdate': profileUpdate},
      requiresAuthentication: true,
    );

    dynamic profileData = responseData['data'];

    if (profileData is! Map<String, dynamic>) {
      throw Exception('Invalid updated profile data received from server');
    }

    return profileData;
  }

  static Future<String> uploadProfilePicture({required String filePath}) async {
    String? token = await UserSession.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Please log in to upload a profile picture');
    }

    FormData formData = FormData.fromMap({
      'picture': await MultipartFile.fromFile(filePath),
    });

    try {
      Response<dynamic> response = await ApiClient.dio.post(
        '/upload_profile_picture',
        data: formData,
        options: Options(
          headers: <String, String>{'Authorization': 'Bearer $token'},
        ),
      );

      if (response.statusCode == 401) {
        await ApiClient.handleSessionExpiry();
        throw Exception('Your session has expired. Please log in again.');
      }

      dynamic decodedBody = response.data;
      if (decodedBody is! Map<String, dynamic>) {
        throw Exception('Invalid profile-picture response from server');
      }

      Map<String, dynamic> responseData = decodedBody;

      if ((response.statusCode != 200 && response.statusCode != 201) ||
          responseData['success'] != true) {
        throw Exception(
          responseData['message'] ?? 'Profile picture upload failed',
        );
      }

      dynamic profileData = responseData['data'];

      if (profileData is! Map<String, dynamic>) {
        throw Exception('Invalid profile-picture data received');
      }

      dynamic pictureUrl = profileData['pictureUrl'];

      if (pictureUrl is! String || pictureUrl.isEmpty) {
        throw Exception('Profile picture URL was not returned by the server');
      }

      return pictureUrl;
    } on DioException catch (error) {
      dynamic errorBody = error.response?.data;

      if (errorBody is Map<String, dynamic>) {
        throw Exception(
          errorBody['message'] ?? 'Profile picture upload failed',
        );
      }

      throw Exception(error.message ?? 'Unable to upload profile picture');
    }
  }
}


// ignore_for_file: prefer_final_locals, prefer_final_in_for_each

import 'api_client.dart';

class SmsService {
  static Future<List<Map<String, dynamic>>> getSmsOutbox({
    required String token,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'get_sms_outbox',
      body: <String, dynamic>{},
      token: token,
    );

    dynamic smsData = responseData['data'];

    if (smsData is! List) {
      return <Map<String, dynamic>>[];
    }

    List<Map<String, dynamic>> smsArray =
        <Map<String, dynamic>>[];

    for (dynamic smsItem in smsData) {
      if (smsItem is Map<String, dynamic>) {
        smsArray.add(smsItem);
      }
    }

    return smsArray;
  }
}

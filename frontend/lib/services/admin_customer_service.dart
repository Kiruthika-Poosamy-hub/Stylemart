// ignore_for_file: prefer_final_locals, prefer_final_in_for_each

import 'api_client.dart';

class AdminCustomerService {
  static Future<List<Map<String, dynamic>>> getCustomerArray({
    String searchKeyword = '',
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'get_customer_array',
      body: <String, dynamic>{'searchKeyword': searchKeyword.trim()},
      requiresAuthentication: true,
    );

    return ioConvertCustomerArray(responseData['data']);
  }

  static List<Map<String, dynamic>> ioConvertCustomerArray(
    dynamic customerData,
  ) {
    if (customerData is! List) {
      return <Map<String, dynamic>>[];
    }

    List<Map<String, dynamic>> customerArray = <Map<String, dynamic>>[];

    for (dynamic customerItem in customerData) {
      if (customerItem is Map<String, dynamic>) {
        customerArray.add(customerItem);
      }
    }

    return customerArray;
  }
}

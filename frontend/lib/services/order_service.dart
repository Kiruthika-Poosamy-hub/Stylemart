
// ignore_for_file: prefer_final_locals, prefer_final_in_for_each

import 'api_client.dart';

class OrderService {
  static Future<Map<String, dynamic>> placeOrder({
    required String customerName,
    required String customerPhone,
    required Map<String, dynamic> deliveryAddress,
    List<Map<String, dynamic>>? itemArray,
  }) async {
    Map<String, dynamic> orderData = <String, dynamic>{
      'customerName': customerName,
      'customerPhone': customerPhone,
      'deliveryAddress': deliveryAddress,
    };

    if (itemArray != null && itemArray.isNotEmpty) {
      orderData['itemArray'] = itemArray;
    }

    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'place_order',
      body: <String, dynamic>{
        'order': orderData,
      },
      requiresAuthentication: true,
    );

    dynamic orderDataResponse = responseData['data'];

    if (orderDataResponse is! Map<String, dynamic>) {
      throw Exception('Invalid order data received from server');
    }

    return orderDataResponse;
  }

  static Future<List<Map<String, dynamic>>> getUserOrderArray() async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'get_user_order_array',
      body: <String, dynamic>{},
      requiresAuthentication: true,
    );

    return ioConvertOrderArray(responseData['data']);
  }

  static Future<List<Map<String, dynamic>>> getAllOrderArray() async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'get_all_order_array',
      body: <String, dynamic>{},
      requiresAuthentication: true,
    );

    return ioConvertOrderArray(responseData['data']);
  }

  static List<Map<String, dynamic>> ioConvertOrderArray(
    dynamic orderData,
  ) {
    if (orderData is! List) {
      return <Map<String, dynamic>>[];
    }

    List<Map<String, dynamic>> orderArray =
        <Map<String, dynamic>>[];

    for (dynamic orderItem in orderData) {
      if (orderItem is Map<String, dynamic>) {
        orderArray.add(orderItem);
      }
    }

    return orderArray;
  }

  static Future<Map<String, dynamic>> getOrderById({
    required String orderId,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'get_order_by_id',
      body: <String, dynamic>{
        'orderId': orderId,
      },
      requiresAuthentication: true,
    );

    dynamic orderData = responseData['data'];

    if (orderData is! Map<String, dynamic>) {
      throw Exception('Invalid order data received from server');
    }

    return orderData;
  }

  static Future<Map<String, dynamic>> updateOrderStatus({
    required String orderId,
    required String status,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'update_order_status',
      body: <String, dynamic>{
        'orderUpdate': <String, dynamic>{
          'orderId': orderId,
          'status': status,
        },
      },
      requiresAuthentication: true,
    );

    dynamic orderData = responseData['data'];

    if (orderData is! Map<String, dynamic>) {
      throw Exception('Invalid updated order data received from server');
    }

    return orderData;
  }

  static Future<Map<String, dynamic>> cancelOrder({
    required String orderId,
  }) async {
    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'cancel_order',
      body: <String, dynamic>{
        'cancelOrder': <String, dynamic>{
          'orderId': orderId,
        },
      },
      requiresAuthentication: true,
    );

    dynamic orderData = responseData['data'];

    if (orderData is! Map<String, dynamic>) {
      throw Exception('Invalid cancelled order data received from server');
    }

    return orderData;
  }
}

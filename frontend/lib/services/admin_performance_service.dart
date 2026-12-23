// ignore_for_file: prefer_final_locals

import 'api_client.dart';

class AdminPerformanceService {
  static Future<Map<String, dynamic>> getPerformanceReport({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    DateTime startDateTime = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );

    DateTime endDateTime = DateTime(
      endDate.year,
      endDate.month,
      endDate.day,
      23,
      59,
      59,
      999,
    );

    Map<String, dynamic> responseData = await ApiClient.post(
      endpoint: 'get_performance_report',
      body: <String, dynamic>{
        'performanceQuery': <String, dynamic>{
          'startDate': startDateTime.toUtc().toIso8601String(),
          'endDate': endDateTime.toUtc().toIso8601String(),
        },
      },
      requiresAuthentication: true,
    );

    dynamic reportData = responseData['data'];

    if (reportData is! Map<String, dynamic>) {
      throw Exception('Invalid performance report received from server');
    }

    return reportData;
  }
}

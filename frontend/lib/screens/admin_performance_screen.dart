import 'package:flutter/material.dart';

import '../services/admin_performance_service.dart';

class AdminPerformanceScreen extends StatefulWidget {
  const AdminPerformanceScreen({super.key});

  @override
  State<AdminPerformanceScreen> createState() {
    return _AdminPerformanceScreenState();
  }
}

class _AdminPerformanceScreenState extends State<AdminPerformanceScreen> {
  DateTime startDate = DateTime.now().subtract(const Duration(days: 29));
  DateTime endDate = DateTime.now();

  Map<String, dynamic> reportData = <String, dynamic>{};
  bool isLoading = false;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    loadPerformanceReport();
  }

  Future<void> loadPerformanceReport() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      Map<String, dynamic> responseData =
          await AdminPerformanceService.getPerformanceReport(
            startDate: startDate,
            endDate: endDate,
          );

      if (!mounted) {
        return;
      }

      setState(() {
        reportData = responseData;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        errorMessage = error.toString().replaceFirst('Exception: ', '');
        isLoading = false;
      });
    }
  }

  Future<void> selectDateRange() async {
    DateTimeRange? selectedRange = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: DateTimeRange(start: startDate, end: endDate),
      helpText: 'Select report date range',
    );

    if (selectedRange == null) {
      return;
    }

    setState(() {
      startDate = selectedRange.start;
      endDate = selectedRange.end;
    });

    await loadPerformanceReport();
  }

  String formatDate(DateTime date) {
    String day = date.day.toString().padLeft(2, '0');
    String month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String formatCurrency(dynamic amount) {
    double value = 0;

    if (amount is num) {
      value = amount.toDouble();
    }

    return '₹${value.toStringAsFixed(2)}';
  }

  String formatNumber(dynamic value) {
    if (value is num) {
      return value.toString();
    }

    return '0';
  }

  List<dynamic> getReportArray(String key) {
    dynamic value = reportData[key];

    if (value is List) {
      return value;
    }

    return <dynamic>[];
  }

  Widget buildSummaryCard({
    required String title,
    required String value,
    required String description,
    required IconData icon,
  }) {
    return Expanded(
      child: Card(
        color: const Color(0xFFFFFAFC),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFE8D8E0)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7EAF2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: const Color(0xFFB51E70), size: 24),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(fontSize: 13, color: Color(0xFF806D77)),
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFB51E70),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                description,
                style: const TextStyle(fontSize: 11, color: Color(0xFF806D77)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildSectionTitle(String title, int count, String countLabel) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFFB51E70),
              ),
            ),
          ),
          Text(
            '$count $countLabel',
            style: const TextStyle(color: Color(0xFF806D77), fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget buildTopSellingProducts() {
    List<dynamic> productArray = getReportArray('topSellingProductArray');
    List<Widget> productCardArray = <Widget>[];

    for (int index = 0; index < productArray.length; index++) {
      dynamic productItem = productArray[index];

      if (productItem is! Map<String, dynamic>) {
        continue;
      }

      productCardArray.add(
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          color: const Color(0xFFFFFAFC),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE8D8E0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 15,
                      backgroundColor: const Color(0xFFF7EAF2),
                      child: Text(
                        '${index + 1}',
                        style: const TextStyle(
                          color: Color(0xFFB51E70),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        productItem['productName']?.toString() ??
                            'Unknown product',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF3D2933),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Units Sold',
                            style: TextStyle(
                              color: Color(0xFF806D77),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${formatNumber(productItem['totalQuantitySold'])} ${formatNumber(productItem['totalQuantitySold']) == '1' ? 'piece' : 'pieces'}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF3D2933),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Revenue',
                            style: TextStyle(
                              color: Color(0xFF806D77),
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            formatCurrency(productItem['totalRevenue']),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFB51E70),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (productCardArray.isEmpty) {
      productCardArray.add(
        buildEmptyMessage('No sales found for this date range.'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildSectionTitle(
          'Top Selling Products',
          productArray.length,
          'products',
        ),
        ...productCardArray,
      ],
    );
  }

  Widget buildLowStockItems() {
    List<dynamic> lowStockItemArray = getReportArray('lowStockItemArray');

    Map<String, List<Map<String, dynamic>>> groupedStockItemArray = {};

    for (dynamic stockItem in lowStockItemArray) {
      if (stockItem is! Map<String, dynamic>) {
        continue;
      }

      String productId = stockItem['productId']?.toString() ?? '';
      String productName =
          stockItem['productName']?.toString() ?? 'Unknown product';
      String category = stockItem['category']?.toString() ?? '';

      String groupKey = productId.isNotEmpty
          ? productId
          : '$productName-$category';

      if (!groupedStockItemArray.containsKey(groupKey)) {
        groupedStockItemArray[groupKey] = <Map<String, dynamic>>[];
      }

      groupedStockItemArray[groupKey]!.add(stockItem);
    }

    List<Widget> productCardArray = <Widget>[];

    for (List<Map<String, dynamic>> stockItemArray
        in groupedStockItemArray.values) {
      if (stockItemArray.isEmpty) {
        continue;
      }

      Map<String, dynamic> firstStockItem = stockItemArray.first;

      List<Widget> sizeRowArray = <Widget>[];

      for (Map<String, dynamic> stockItem in stockItemArray) {
        int quantity =
            int.tryParse(stockItem['quantity']?.toString() ?? '') ?? 0;

        Color quantityColor = quantity <= 2
            ? const Color(0xFFC62828)
            : const Color(0xFFB56A16);

        Color quantityBackgroundColor = quantity <= 2
            ? const Color(0xFFFFEBEE)
            : const Color(0xFFFFF3E0);

        sizeRowArray.add(
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Size ${stockItem['size'] ?? '-'}',
                    style: const TextStyle(
                      color: Color(0xFF5F5058),
                      fontSize: 14,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: quantityBackgroundColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$quantity left',
                    style: TextStyle(
                      color: quantityColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      productCardArray.add(
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          color: const Color(0xFFFFFAFC),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE8D8E0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  firstStockItem['productName']?.toString() ??
                      'Unknown product',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    color: Color(0xFF333033),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  firstStockItem['category']?.toString() ?? '',
                  style: const TextStyle(
                    color: Color(0xFF806D77),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 4),
                const Divider(height: 12),
                ...sizeRowArray,
              ],
            ),
          ),
        ),
      );
    }

    if (productCardArray.isEmpty) {
      productCardArray.add(
        buildEmptyMessage('No sizes are currently low on stock.'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        buildSectionTitle('Low Stock Sizes', lowStockItemArray.length, 'sizes'),
        ...productCardArray,
      ],
    );
  }

  Widget buildEmptyMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8D8E0)),
      ),
      child: Text(message, style: const TextStyle(color: Color(0xFF806D77))),
    );
  }

  Widget buildReportContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            buildSummaryCard(
              title: 'Total Orders',
              value: formatNumber(reportData['totalOrders']),
              description: 'Orders received in this period',
              icon: Icons.receipt_long_outlined,
            ),
            const SizedBox(width: 12),
            buildSummaryCard(
              title: 'Total Revenue',
              value: formatCurrency(reportData['totalRevenue']),
              description: 'Excluding cancelled orders',
              icon: Icons.currency_rupee,
            ),
          ],
        ),
        buildTopSellingProducts(),
        buildLowStockItems(),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFFAFC),
        foregroundColor: const Color(0xFF333033),
        elevation: 0,
        scrolledUnderElevation: 1,
        title: const Text(
          'Performance Report',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: loadPerformanceReport,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                color: const Color(0xFFFFFAFC),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0xFFE8D8E0)),
                ),
                child: ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7EAF2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.calendar_month,
                      color: Color(0xFFB51E70),
                    ),
                  ),
                  title: const Text(
                    'Report Date Range',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${formatDate(startDate)} - ${formatDate(endDate)}',
                  ),
                  trailing: const Icon(
                    Icons.edit_calendar,
                    color: Color(0xFFB51E70),
                  ),
                  onTap: isLoading ? null : selectDateRange,
                ),
              ),
              const SizedBox(height: 16),
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                ),
              if (!isLoading && errorMessage.isNotEmpty)
                Column(
                  children: [
                    buildEmptyMessage(errorMessage),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: loadPerformanceReport,
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFB51E70),
                        minimumSize: const Size(0, 48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              if (!isLoading && errorMessage.isEmpty) buildReportContent(),
            ],
          ),
        ),
      ),
    );
  }
}

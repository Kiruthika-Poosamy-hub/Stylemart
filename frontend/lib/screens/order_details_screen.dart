// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each, must_be_immutable

import 'package:flutter/material.dart';

import '../services/order_service.dart';

class OrderDetailsScreen extends StatefulWidget {
  String orderId;

  OrderDetailsScreen({super.key, required this.orderId});

  @override
  State<OrderDetailsScreen> createState() {
    return OrderDetailsScreenState();
  }
}

class OrderDetailsScreenState extends State<OrderDetailsScreen> {
  Map<String, dynamic>? order;
  bool isLoading = true;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    loadOrderDetails();
  }

  Future<void> loadOrderDetails() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      Map<String, dynamic> fetchedOrder = await OrderService.getOrderById(
        orderId: widget.orderId,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        order = fetchedOrder;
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

  String formatDate(dynamic dateValue) {
    if (dateValue == null) {
      return 'Date unavailable';
    }

    DateTime? date = DateTime.tryParse(dateValue.toString());

    if (date == null) {
      return 'Date unavailable';
    }

    DateTime localDate = date.toLocal();

    return '${localDate.day.toString().padLeft(2, '0')}/'
        '${localDate.month.toString().padLeft(2, '0')}/'
        '${localDate.year} '
        '${localDate.hour.toString().padLeft(2, '0')}:'
        '${localDate.minute.toString().padLeft(2, '0')}';
  }

  Color getStatusColor(String status) {
    if (status == 'placed') {
      return const Color(0xFF1976D2);
    }

    if (status == 'shipped') {
      return const Color(0xFF8E44AD);
    }

    if (status == 'delivered') {
      return Colors.green;
    }

    if (status == 'cancelled') {
      return Colors.red;
    }

    return const Color(0xFF806D77);
  }

  Widget buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: Color(0xFF791860),
        ),
      ),
    );
  }

  Widget buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF806D77), fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF333033),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildTrackingTimeline(String status) {
    List<Map<String, dynamic>> trackingArray = <Map<String, dynamic>>[
      <String, dynamic>{
        'title': 'Order Placed',
        'description': 'Your order has been received.',
        'icon': Icons.receipt_long_outlined,
      },
      <String, dynamic>{
        'title': 'Shipped',
        'description': 'Your order is on its way.',
        'icon': Icons.local_shipping_outlined,
      },
      <String, dynamic>{
        'title': 'Delivered',
        'description': 'Your order has been delivered.',
        'icon': Icons.home_outlined,
      },
    ];

    int completedIndex = -1;

    if (status == 'placed') {
      completedIndex = 0;
    }

    if (status == 'shipped') {
      completedIndex = 1;
    }

    if (status == 'delivered') {
      completedIndex = 2;
    }

    if (status == 'cancelled') {
      return Card(
        color: const Color(0xFFFFF1F1),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE8D8E0)),
        ),
        child: const ListTile(
          leading: Icon(Icons.cancel_outlined, color: Colors.red, size: 30),
          title: Text(
            'Order Cancelled',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
          ),
          subtitle: Text('This order has been cancelled.'),
        ),
      );
    }

    return Column(
      children: [
        for (int index = 0; index < trackingArray.length; index++)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 42,
                child: Column(
                  children: [
                    Icon(
                      trackingArray[index]['icon'] as IconData,
                      color: index <= completedIndex
                          ? const Color(0xFFB51E70)
                          : Colors.grey.shade400,
                      size: 25,
                    ),
                    if (index < trackingArray.length - 1)
                      Container(
                        width: 2,
                        height: 42,
                        color: index < completedIndex
                            ? const Color(0xFFB51E70)
                            : Colors.grey.shade300,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(left: 8, bottom: 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trackingArray[index]['title'] as String,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: index <= completedIndex
                              ? const Color(0xFF7F164D)
                              : Colors.grey,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        trackingArray[index]['description'] as String,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF806D77),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget buildOrderDetails() {
    Map<String, dynamic> currentOrder = order ?? <String, dynamic>{};

    String orderId = (currentOrder['orderId'] ?? '').toString();
    String status = (currentOrder['status'] ?? 'unknown').toString();
    dynamic itemValue = currentOrder['itemArray'];
    List<dynamic> itemArray = itemValue is List ? itemValue : <dynamic>[];
    dynamic totalValue = currentOrder['totalPrice'];
    num totalPrice = totalValue is num ? totalValue : 0;

    dynamic addressValue = currentOrder['deliveryAddress'];
    Map<String, dynamic> address = addressValue is Map<String, dynamic>
        ? addressValue
        : <String, dynamic>{};

    return RefreshIndicator(
      color: const Color(0xFFB51E70),
      onRefresh: loadOrderDetails,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 0,
            color: const Color(0xFFFFFAFC),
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
                      const Expanded(
                        child: Text(
                          'Order Status',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: getStatusColor(status).withAlpha(25),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            color: getStatusColor(status),
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    'Order ID: $orderId',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Ordered on ${formatDate(currentOrder['createdAt'])}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF806D77),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          buildSectionTitle('Track Your Order'),
          Card(
            elevation: 0,
            color: const Color(0xFFFFFAFC),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFFE8D8E0)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: buildTrackingTimeline(status),
            ),
          ),
          const SizedBox(height: 18),
          buildSectionTitle('Ordered Items'),
          for (dynamic itemValue in itemArray)
            if (itemValue is Map<String, dynamic>)
              Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                color: const Color(0xFFFFFAFC),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: const BorderSide(color: Color(0xFFE8D8E0)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.shopping_bag_outlined,
                        color: Color(0xFFB51E70),
                        size: 32,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (itemValue['productName'] ?? 'Product')
                                  .toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                                color: Color(0xFF791860),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text('Size: ${itemValue['size'] ?? '-'}'),
                            Text('Quantity: ${itemValue['quantity'] ?? 0}'),
                            Text(
                              'Price: ₹${(itemValue['price'] is num ? itemValue['price'] as num : 0).toStringAsFixed(2)} each',
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          const SizedBox(height: 10),
          buildSectionTitle('Payment Summary'),
          Card(
            elevation: 0,
            color: const Color(0xFFFFFAFC),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFFE8D8E0)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  buildInfoRow(
                    'Payment Method',
                    (currentOrder['paymentMethod'] ?? 'Unknown').toString() ==
                            'cashOnDelivery'
                        ? 'Cash on Delivery'
                        : (currentOrder['paymentMethod'] ?? 'Unknown')
                              .toString(),
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Amount',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '₹${totalPrice.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF791860),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          buildSectionTitle('Delivery Details'),
          Card(
            elevation: 0,
            color: const Color(0xFFFFFAFC),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFFE8D8E0)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildInfoRow(
                    'Name',
                    (address['name'] ?? currentOrder['customerName'] ?? '-')
                        .toString(),
                  ),
                  buildInfoRow(
                    'Phone',
                    (address['phone'] ?? currentOrder['customerPhone'] ?? '-')
                        .toString(),
                  ),
                  buildInfoRow('Street', (address['street'] ?? '-').toString()),
                  buildInfoRow('City', (address['city'] ?? '-').toString()),
                  buildInfoRow(
                    'PIN Code',
                    (address['pinCode'] ?? '-').toString(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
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
          'Order Details',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFFB51E70)),
              )
            : errorMessage.isNotEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.cloud_off_outlined,
                        size: 48,
                        color: Color(0xFFB51E70),
                      ),
                      const SizedBox(height: 12),
                      Text(errorMessage, textAlign: TextAlign.center),
                      const SizedBox(height: 16),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFB51E70),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: loadOrderDetails,
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                ),
              )
            : buildOrderDetails(),
      ),
    );
  }
}

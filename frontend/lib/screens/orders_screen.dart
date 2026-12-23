// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each

import 'package:flutter/material.dart';

import '../services/order_service.dart';
import 'order_details_screen.dart';

class OrdersScreen extends StatefulWidget {
  const OrdersScreen({super.key});

  @override
  State<OrdersScreen> createState() {
    return OrdersScreenState();
  }
}

class OrdersScreenState extends State<OrdersScreen> {
  static OrdersScreenState? instance;

  static Future<void> refreshOrders() async {
    if (instance != null && instance!.updatingOrderSet.isEmpty) {
      await instance!.loadOrderArray();
    }
  }

  List<Map<String, dynamic>> orderArray = <Map<String, dynamic>>[];
  bool isLoading = true;
  String errorMessage = '';
  Set<String> updatingOrderSet = <String>{};

  @override
  void initState() {
    super.initState();
    instance = this;
    loadOrderArray();
  }

  @override
  void dispose() {
    if (instance == this) {
      instance = null;
    }

    super.dispose();
  }

  Future<void> loadOrderArray() async {
    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      List<Map<String, dynamic>> fetchedOrderArray =
          await OrderService.getUserOrderArray();

      if (!mounted) {
        return;
      }

      setState(() {
        orderArray = fetchedOrderArray;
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

  Future<void> openOrderDetails(String orderId) async {
    if (orderId.isEmpty) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) {
          return OrderDetailsScreen(orderId: orderId);
        },
      ),
    );

    if (!mounted) {
      return;
    }

    await loadOrderArray();
  }

  Future<void> cancelOrder(String orderId) async {
    if (orderId.isEmpty || updatingOrderSet.contains(orderId)) {
      return;
    }

    bool? shouldCancel = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cancel Order'),
          content: const Text('Are you sure you want to cancel this order?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Keep Order'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Cancel Order'),
            ),
          ],
        );
      },
    );

    if (shouldCancel != true || !mounted) {
      return;
    }

    setState(() {
      updatingOrderSet.add(orderId);
    });

    try {
      await OrderService.cancelOrder(orderId: orderId);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order cancelled successfully')),
      );

      await loadOrderArray();
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          updatingOrderSet.remove(orderId);
        });
      }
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
        '${localDate.year}';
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

  Widget buildOrderCard(Map<String, dynamic> order) {
    String orderId = (order['orderId'] ?? '').toString();
    String status = (order['status'] ?? 'unknown').toString();
    dynamic itemValue = order['itemArray'];
    List<dynamic> itemList = itemValue is List ? itemValue : <dynamic>[];
    dynamic totalValue = order['totalPrice'];
    num totalPrice = totalValue is num ? totalValue : 0;
    bool isUpdating = updatingOrderSet.contains(orderId);

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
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
            Row(
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  color: Color(0xFFB51E70),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Order #${orderId.length > 8 ? orderId.substring(0, 8) : orderId}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF791860),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: getStatusColor(status).withAlpha(25),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: getStatusColor(status),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Ordered on ${formatDate(order['createdAt'])}',
              style: const TextStyle(fontSize: 12, color: Color(0xFF806D77)),
            ),
            const Divider(height: 20),
            for (dynamic itemValue in itemList)
              if (itemValue is Map<String, dynamic>)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.shopping_bag_outlined,
                        size: 20,
                        color: Color(0xFFB51E70),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              (itemValue['productName'] ?? 'Product')
                                  .toString(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              'Size: ${itemValue['size']}  |  Quantity: ${itemValue['quantity']}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF806D77),
                              ),
                            ),
                            Text(
                              '₹${(itemValue['price'] is num ? itemValue['price'] as num : 0).toStringAsFixed(2)} each',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
            const Divider(height: 12),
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
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF791860),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Cash on Delivery',
              style: TextStyle(fontSize: 12, color: Color(0xFF806D77)),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: orderId.isEmpty
                    ? null
                    : () {
                        openOrderDetails(orderId);
                      },
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('View Details'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB51E70),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            if (status == 'placed') ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isUpdating
                      ? null
                      : () {
                          cancelOrder(orderId);
                        },
                  icon: isUpdating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.cancel_outlined),
                  label: const Text('Cancel Order'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    minimumSize: const Size(double.infinity, 48),
                    side: const BorderSide(color: Color(0xFFFFCDD2)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildOrderContent() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFB51E70)),
      );
    }

    if (errorMessage.isNotEmpty) {
      return Center(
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
                onPressed: loadOrderArray,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFB51E70),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(120, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    if (orderArray.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              size: 70,
              color: Color(0xFFB51E70),
            ),
            const SizedBox(height: 14),
            const Text(
              'No orders yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: Color(0xFF791860),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your orders will appear here.',
              style: TextStyle(color: Color(0xFF806D77)),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
              },
              icon: const Icon(Icons.shopping_bag_outlined),
              label: const Text('Continue Shopping'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFB51E70),
                foregroundColor: Colors.white,
                minimumSize: const Size(200, 48),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: const Color(0xFFB51E70),
      onRefresh: loadOrderArray,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: orderArray.length,
        itemBuilder: (context, index) {
          return buildOrderCard(orderArray[index]);
        },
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
          'My Orders',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(child: buildOrderContent()),
    );
  }
}

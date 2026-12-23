// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each

import 'package:flutter/material.dart';

import '../services/order_service.dart';
import 'order_details_screen.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() {
    return AdminOrdersScreenState();
  }
}

class AdminOrdersScreenState extends State<AdminOrdersScreen> {
  static AdminOrdersScreenState? instance;

  static Future<void> refreshOrders() async {
    if (instance != null && instance!.updatingOrderId == null) {
      await instance!.loadOrderArray();
    }
  }

  List<Map<String, dynamic>> orderArray = <Map<String, dynamic>>[];
  bool isLoading = true;
  String? errorMessage;
  String selectedFilter = 'all';
  String? updatingOrderId;

  TextEditingController searchController = TextEditingController();

  String searchKeyword = '';

  static const Color primaryColor = Color(0xFF7F164D);
  static const Color backgroundColor = Color(0xFFFFFAFC);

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

    searchController.dispose();
    super.dispose();
  }

  Future<void> loadOrderArray() async {
    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      List<Map<String, dynamic>> responseArray =
          await OrderService.getAllOrderArray();

      if (!mounted) {
        return;
      }

      responseArray.sort((firstOrder, secondOrder) {
        DateTime firstDate =
            DateTime.tryParse(firstOrder['createdAt']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0);

        DateTime secondDate =
            DateTime.tryParse(secondOrder['createdAt']?.toString() ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0);

        return secondDate.compareTo(firstDate);
      });

      setState(() {
        orderArray = responseArray;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage = error.toString();
      });
    }
  }

  List<Map<String, dynamic>> get filteredOrderArray {
    return orderArray.where((orderItem) {
      String status = orderItem['status']?.toString() ?? '';

      if (selectedFilter != 'all' && status != selectedFilter) {
        return false;
      }

      if (searchKeyword.isEmpty) {
        return true;
      }

      String customerName = orderItem['customerName']?.toString() ?? '';

      String customerPhone = orderItem['customerPhone']?.toString() ?? '';

      String orderId = orderItem['orderId']?.toString() ?? '';

      String keyword = searchKeyword.toLowerCase();

      return customerName.toLowerCase().contains(keyword) ||
          customerPhone.toLowerCase().contains(keyword) ||
          orderId.toLowerCase().contains(keyword);
    }).toList();
  }

  Map<String, List<Map<String, dynamic>>> get groupedOrderArray {
    Map<String, List<Map<String, dynamic>>> resultMap =
        <String, List<Map<String, dynamic>>>{};

    for (Map<String, dynamic> orderItem in filteredOrderArray) {
      String customerName =
          orderItem['customerName']?.toString().trim().isNotEmpty == true
          ? orderItem['customerName'].toString().trim()
          : 'Unknown Customer';

      String customerPhone =
          orderItem['customerPhone']?.toString().trim() ?? '';

      String groupKey = '$customerName|$customerPhone';

      resultMap.putIfAbsent(groupKey, () {
        return <Map<String, dynamic>>[];
      });

      resultMap[groupKey]!.add(orderItem);
    }

    return resultMap;
  }

  Future<void> openOrderDetails(String orderId) async {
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

  Future<void> updateStatus({
    required Map<String, dynamic> orderItem,
    required String newStatus,
  }) async {
    String orderId = orderItem['orderId']?.toString() ?? '';

    if (orderId.isEmpty) {
      showMessage('Order ID is missing.');
      return;
    }

    String currentStatus = orderItem['status']?.toString() ?? '';

    if (currentStatus == 'cancelled' || currentStatus == 'delivered') {
      showMessage('This order cannot be updated.');
      return;
    }

    bool confirmed =
        await showDialog<bool>(
          context: context,
          builder: (dialogContext) {
            return AlertDialog(
              title: const Text('Update Order Status'),
              content: Text(
                'Change this order status to '
                '${formatStatus(newStatus)}?',
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(dialogContext).pop(false);
                  },
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  onPressed: () {
                    Navigator.of(dialogContext).pop(true);
                  },
                  child: const Text('Confirm'),
                ),
              ],
            );
          },
        ) ??
        false;

    if (!confirmed || !mounted) {
      return;
    }

    setState(() {
      updatingOrderId = orderId;
    });

    try {
      await OrderService.updateOrderStatus(orderId: orderId, status: newStatus);

      if (!mounted) {
        return;
      }

      showMessage('Order status updated to ${formatStatus(newStatus)}.');

      await loadOrderArray();
    } catch (error) {
      if (!mounted) {
        return;
      }

      showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          updatingOrderId = null;
        });
      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: primaryColor),
    );
  }

  String formatStatus(String status) {
    if (status.isEmpty) {
      return 'Unknown';
    }

    return status[0].toUpperCase() + status.substring(1);
  }

  String formatDate(dynamic dateValue) {
    DateTime? date = DateTime.tryParse(dateValue?.toString() ?? '');

    if (date == null) {
      return 'Date unavailable';
    }

    DateTime localDate = date.toLocal();

    String day = localDate.day.toString().padLeft(2, '0');
    String month = localDate.month.toString().padLeft(2, '0');

    return '$day/$month/${localDate.year}';
  }

  String formatPrice(dynamic price) {
    num amount = price is num
        ? price
        : num.tryParse(price?.toString() ?? '') ?? 0;

    return '₹${amount.toStringAsFixed(2)}';
  }

  Color statusColor(String status) {
    if (status == 'delivered') {
      return Colors.green;
    }

    if (status == 'shipped') {
      return Colors.blue;
    }

    if (status == 'cancelled') {
      return Colors.red;
    }

    return Colors.orange;
  }

  List<Map<String, dynamic>> getItemArray(Map<String, dynamic> orderItem) {
    dynamic itemData = orderItem['itemArray'];

    if (itemData is! List) {
      return <Map<String, dynamic>>[];
    }

    List<Map<String, dynamic>> resultArray = <Map<String, dynamic>>[];

    for (dynamic item in itemData) {
      if (item is Map<String, dynamic>) {
        resultArray.add(item);
      }
    }

    return resultArray;
  }

  Widget buildSearchSection() {
    return TextField(
      controller: searchController,
      onChanged: (value) {
        setState(() {
          searchKeyword = value.trim();
        });
      },
      decoration: InputDecoration(
        hintText: 'Search name, mobile number or order ID',
        prefixIcon: const Icon(Icons.search, color: primaryColor),
        suffixIcon: searchKeyword.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: () {
                  searchController.clear();
                  setState(() {
                    searchKeyword = '';
                  });
                },
                icon: const Icon(Icons.close),
              )
            : null,
        filled: true,
        fillColor: const Color(0xFFF7EAF2),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFE8D8E0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primaryColor, width: 1.5),
        ),
      ),
    );
  }

  Widget buildFilterSection() {
    List<Map<String, String>> filterArray = <Map<String, String>>[
      <String, String>{'value': 'all', 'label': 'All'},
      <String, String>{'value': 'placed', 'label': 'Placed'},
      <String, String>{'value': 'shipped', 'label': 'Shipped'},
      <String, String>{'value': 'delivered', 'label': 'Delivered'},
      <String, String>{'value': 'cancelled', 'label': 'Cancelled'},
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filterArray.map((filterItem) {
          bool isSelected = selectedFilter == filterItem['value'];

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filterItem['label']!),
              selected: isSelected,
              selectedColor: const Color(0xFFF4E5ED),
              labelStyle: TextStyle(
                color: isSelected ? primaryColor : Colors.black87,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              onSelected: (selected) {
                setState(() {
                  selectedFilter = filterItem['value']!;
                });
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget buildStatusDropdown(Map<String, dynamic> orderItem) {
    String orderId = orderItem['orderId']?.toString() ?? '';
    String currentStatus = orderItem['status']?.toString() ?? 'placed';

    if (currentStatus == 'cancelled' || currentStatus == 'delivered') {
      return const SizedBox.shrink();
    }

    List<DropdownMenuItem<String>> statusItemArray =
        <DropdownMenuItem<String>>[];

    if (currentStatus == 'placed') {
      statusItemArray.add(
        const DropdownMenuItem<String>(
          value: 'shipped',
          child: Text('Mark as Shipped'),
        ),
      );
    }

    if (currentStatus == 'shipped') {
      statusItemArray.add(
        const DropdownMenuItem<String>(
          value: 'delivered',
          child: Text('Mark as Delivered'),
        ),
      );
    }

    if (statusItemArray.isEmpty) {
      return const SizedBox.shrink();
    }

    if (updatingOrderId == orderId) {
      return const SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(strokeWidth: 2, color: primaryColor),
      );
    }

    return DropdownButtonFormField<String>(
      initialValue: null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Update Status',
        filled: true,
        fillColor: const Color(0xFFF7EAF2),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFE8D8E0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primaryColor, width: 1.5),
        ),
      ),
      items: statusItemArray,
      onChanged: (newStatus) {
        if (newStatus == null) {
          return;
        }

        updateStatus(orderItem: orderItem, newStatus: newStatus);
      },
    );
  }

  Widget buildOrderCard(Map<String, dynamic> orderItem) {
    String orderId = orderItem['orderId']?.toString() ?? 'Unknown';

    String status = orderItem['status']?.toString() ?? 'placed';

    List<Map<String, dynamic>> itemArray = getItemArray(orderItem);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: backgroundColor,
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
                const Icon(Icons.receipt_long_outlined, color: primaryColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Order #${orderId.length > 8 ? orderId.substring(0, 8) : orderId}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: primaryColor,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor(status).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    formatStatus(status),
                    style: TextStyle(
                      color: statusColor(status),
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Order date: ${formatDate(orderItem['createdAt'])}',
              style: const TextStyle(color: Colors.black54),
            ),
            const SizedBox(height: 12),
            const Divider(),
            Text(
              '${itemArray.length} item(s)',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            ...itemArray.map((item) {
              String name = item['productName']?.toString() ?? 'Product';

              String size = item['size']?.toString() ?? '-';

              String quantity = item['quantity']?.toString() ?? '1';

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(
                  '$name  •  Size: $size  •  Qty: $quantity',
                  style: const TextStyle(color: Colors.black87, fontSize: 13),
                ),
              );
            }),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Order Total',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  formatPrice(orderItem['totalPrice']),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: orderId == 'Unknown'
                    ? null
                    : () {
                        openOrderDetails(orderId);
                      },
                icon: const Icon(Icons.visibility_outlined),
                label: const Text('View Order Details'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryColor,
                  minimumSize: const Size(0, 48),
                  side: const BorderSide(color: Color(0xFFE8D8E0)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            if (status != 'cancelled' && status != 'delivered') ...[
              const SizedBox(height: 10),
              buildStatusDropdown(orderItem),
            ],
          ],
        ),
      ),
    );
  }

  Widget buildCustomerGroup({
    required String groupKey,
    required List<Map<String, dynamic>> customerOrderArray,
  }) {
    Map<String, dynamic> firstOrder = customerOrderArray.first;

    String customerName =
        firstOrder['customerName']?.toString().trim().isNotEmpty == true
        ? firstOrder['customerName'].toString().trim()
        : 'Unknown Customer';

    String customerPhone = firstOrder['customerPhone']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: backgroundColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE8D8E0)),
      ),
      child: ExpansionTile(
        key: PageStorageKey<String>(groupKey),
        initiallyExpanded: searchKeyword.isNotEmpty,
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFF4E5ED),
          child: const Icon(Icons.person_outline, color: primaryColor),
        ),
        title: Text(
          customerName,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: primaryColor,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (customerPhone.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                customerPhone,
                style: const TextStyle(color: Colors.black54, fontSize: 12),
              ),
            ],
            const SizedBox(height: 4),
            Text(
              '${customerOrderArray.length} order(s)',
              style: const TextStyle(color: Colors.black54, fontSize: 12),
            ),
          ],
        ),
        children: customerOrderArray.map((orderItem) {
          return buildOrderCard(orderItem);
        }).toList(),
      ),
    );
  }

  Widget buildBody() {
    if (isLoading && orderArray.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: primaryColor),
      );
    }

    if (errorMessage != null && orderArray.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 44),
              const SizedBox(height: 12),
              Text(errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: primaryColor,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: loadOrderArray,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    Map<String, List<Map<String, dynamic>>> displayMap = groupedOrderArray;

    if (displayMap.isEmpty) {
      return RefreshIndicator(
        onRefresh: loadOrderArray,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 100),
            const Icon(
              Icons.search_off_outlined,
              size: 60,
              color: Color(0xFFB99AAA),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                searchKeyword.isNotEmpty
                    ? 'No matching orders found.'
                    : selectedFilter == 'all'
                    ? 'No orders found.'
                    : 'No ${formatStatus(selectedFilter)} orders found.',
                style: const TextStyle(color: Colors.black54, fontSize: 15),
              ),
            ),
          ],
        ),
      );
    }

    List<String> groupKeyArray = displayMap.keys.toList();

    return RefreshIndicator(
      onRefresh: loadOrderArray,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: groupKeyArray.length,
        itemBuilder: (context, index) {
          String groupKey = groupKeyArray[index];

          return buildCustomerGroup(
            groupKey: groupKey,
            customerOrderArray: displayMap[groupKey]!,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: backgroundColor,
        foregroundColor: const Color(0xFF333033),
        elevation: 0,
        scrolledUnderElevation: 1,
        title: const Text(
          'Manage Orders',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: buildSearchSection(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: buildFilterSection(),
          ),
          Expanded(child: buildBody()),
        ],
      ),
    );
  }
}

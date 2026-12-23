// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each, must_be_immutable

import 'package:flutter/material.dart';

import '../models/user_session.dart';
import '../services/order_service.dart';
import '../services/profile_service.dart';

class CheckoutScreen extends StatefulWidget {
  CheckoutScreen({
    super.key,
    required this.itemArray,
    required this.isCartCheckout,
  });

  List<Map<String, dynamic>> itemArray;
  bool isCartCheckout;

  @override
  State<CheckoutScreen> createState() {
    return CheckoutScreenState();
  }
}

class CheckoutScreenState extends State<CheckoutScreen> {
  TextEditingController nameController = TextEditingController();
  TextEditingController phoneController = TextEditingController();
  TextEditingController streetController = TextEditingController();
  TextEditingController cityController = TextEditingController();
  TextEditingController pinCodeController = TextEditingController();

  bool isLoading = true;
  bool isPlacingOrder = false;
  String errorMessage = '';

  @override
  void initState() {
    super.initState();
    loadCustomerDetails();
  }

  Future<void> loadCustomerDetails() async {
    String? userName = await UserSession.getUserName();
    String? mobileNumber = await UserSession.getMobileNumber();

    nameController.text = userName ?? '';
    phoneController.text = mobileNumber ?? '';

    try {
      Map<String, dynamic> profileData = await ProfileService.getUserProfile();

      dynamic savedUserName = profileData['userName'];
      dynamic addressData = profileData['deliveryAddress'];

      if (savedUserName is String && savedUserName.isNotEmpty) {
        nameController.text = savedUserName;
      }

      if (addressData is Map<String, dynamic>) {
        streetController.text = addressData['street']?.toString() ?? '';
        cityController.text = addressData['city']?.toString() ?? '';
        pinCodeController.text = addressData['pinCode']?.toString() ?? '';
      }
    } catch (error) {
      debugPrint('Saved checkout details could not be loaded: $error');
    }

    if (!mounted) {
      return;
    }

    setState(() {
      isLoading = false;
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    streetController.dispose();
    cityController.dispose();
    pinCodeController.dispose();
    super.dispose();
  }

  num get totalPrice {
    num total = 0;

    for (Map<String, dynamic> item in widget.itemArray) {
      dynamic priceValue = item['price'];
      dynamic quantityValue = item['quantity'];

      num price = priceValue is num ? priceValue : 0;
      int quantity = quantityValue is num ? quantityValue.toInt() : 0;

      total += price * quantity;
    }

    return total;
  }

  int get totalQuantity {
    int total = 0;

    for (Map<String, dynamic> item in widget.itemArray) {
      dynamic quantityValue = item['quantity'];

      if (quantityValue is num) {
        total += quantityValue.toInt();
      }
    }

    return total;
  }

  String getItemName(Map<String, dynamic> item) {
    return (item['productName'] ?? 'Product').toString();
  }

  String getItemSize(Map<String, dynamic> item) {
    return (item['size'] ?? '').toString();
  }

  num getItemPrice(Map<String, dynamic> item) {
    dynamic value = item['price'];
    return value is num ? value : 0;
  }

  int getItemQuantity(Map<String, dynamic> item) {
    dynamic value = item['quantity'];
    return value is num ? value.toInt() : 0;
  }

  Future<void> placeOrder() async {
    if (isPlacingOrder) {
      return;
    }

    String customerName = nameController.text.trim();
    String customerPhone = phoneController.text.trim();
    String street = streetController.text.trim();
    String city = cityController.text.trim();
    String pinCode = pinCodeController.text.trim();

    if (customerName.isEmpty ||
        customerPhone.isEmpty ||
        street.isEmpty ||
        city.isEmpty ||
        pinCode.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please complete all delivery details.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!RegExp(r'^[0-9]{10}$').hasMatch(customerPhone)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid 10-digit mobile number.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (!RegExp(r'^[0-9]{6}$').hasMatch(pinCode)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid 6-digit PIN code.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (widget.itemArray.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('There are no items to order.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isPlacingOrder = true;
      errorMessage = '';
    });

    try {
      Map<String, dynamic> deliveryAddress = <String, dynamic>{
        'name': customerName,
        'phone': customerPhone,
        'street': street,
        'city': city,
        'pinCode': pinCode,
      };

      List<Map<String, dynamic>>? orderItemArray;

      if (!widget.isCartCheckout) {
        orderItemArray = <Map<String, dynamic>>[];

        for (Map<String, dynamic> item in widget.itemArray) {
          orderItemArray.add(<String, dynamic>{
            'productId': (item['productId'] ?? '').toString(),
            'size': getItemSize(item),
            'quantity': getItemQuantity(item),
          });
        }
      }

      Map<String, dynamic> order = await OrderService.placeOrder(
        customerName: customerName,
        customerPhone: customerPhone,
        deliveryAddress: deliveryAddress,
        itemArray: orderItemArray,
      );

      if (!mounted) {
        return;
      }

      String orderId = (order['orderId'] ?? '').toString();

      await showOrderConfirmation(orderId);
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() {
          isPlacingOrder = false;
        });
      }
    }
  }

  Future<void> showOrderConfirmation(String orderId) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.check_circle_outline,
                size: 68,
                color: Colors.green,
              ),
              const SizedBox(height: 14),
              const Text(
                'Order Placed Successfully!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF791860),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Thank you for shopping with StyleMart.',
                textAlign: TextAlign.center,
              ),
              if (orderId.isNotEmpty) ...[
                const SizedBox(height: 12),
                const Text(
                  'Your Order ID',
                  style: TextStyle(color: Color(0xFF806D77)),
                ),
                const SizedBox(height: 4),
                SelectableText(
                  orderId,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF7F164D),
                  ),
                ),
              ],
              const SizedBox(height: 12),
              const Text(
                'Payment method: Cash on Delivery',
                textAlign: TextAlign.center,
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          actions: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  Navigator.of(context).pop(true);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFB51E70),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Continue Shopping'),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: const Color(0xFFB51E70)),
          filled: true,
          fillColor: const Color(0xFFF7EAF2),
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
            borderSide: const BorderSide(color: Color(0xFFB51E70), width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget buildOrderSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAFC),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE8D8E0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Summary',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: Color(0xFF791860),
            ),
          ),
          const SizedBox(height: 12),
          for (Map<String, dynamic> item in widget.itemArray)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          getItemName(item),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Size: ${getItemSize(item)}  |  Qty: ${getItemQuantity(item)}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF806D77),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '₹${(getItemPrice(item) * getItemQuantity(item)).toStringAsFixed(2)}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          const Divider(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total items: $totalQuantity',
                style: const TextStyle(color: Color(0xFF806D77)),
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
          const SizedBox(height: 6),
          const Text(
            'Final amount is calculated by the server using current product prices.',
            style: TextStyle(fontSize: 11, color: Color(0xFF806D77)),
          ),
        ],
      ),
    );
  }

  Widget buildCheckoutContent() {
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFB51E70)),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        buildOrderSummary(),
        const SizedBox(height: 20),
        const Text(
          'Customer Details',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Color(0xFF791860),
          ),
        ),
        const SizedBox(height: 12),
        buildTextField(
          label: 'Full name',
          controller: nameController,
          icon: Icons.person_outline,
        ),
        buildTextField(
          label: 'Mobile number',
          controller: phoneController,
          icon: Icons.phone_outlined,
          keyboardType: TextInputType.phone,
        ),
        const SizedBox(height: 8),
        const Text(
          'Delivery Address',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Color(0xFF791860),
          ),
        ),
        const SizedBox(height: 12),
        buildTextField(
          label: 'House number, street and area',
          controller: streetController,
          icon: Icons.home_outlined,
          maxLines: 2,
        ),
        buildTextField(
          label: 'City',
          controller: cityController,
          icon: Icons.location_city_outlined,
        ),
        buildTextField(
          label: 'PIN code',
          controller: pinCodeController,
          icon: Icons.pin_drop_outlined,
          keyboardType: TextInputType.number,
        ),
        const SizedBox(height: 8),
        const Text(
          'Payment Method',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w600,
            color: Color(0xFF791860),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFB51E70)),
          ),
          child: const Row(
            children: [
              Icon(Icons.money, color: Color(0xFFB51E70)),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Cash on Delivery',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Icon(Icons.check_circle, color: Color(0xFFB51E70)),
            ],
          ),
        ),
        if (errorMessage.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(
            errorMessage,
            style: const TextStyle(
              color: Colors.red,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
        const SizedBox(height: 20),
        SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: isPlacingOrder ? null : placeOrder,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFB51E70),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: isPlacingOrder
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text(
                    'Place Order',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
          ),
        ),
        const SizedBox(height: 16),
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
          'Checkout',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(child: buildCheckoutContent()),
    );
  }
}

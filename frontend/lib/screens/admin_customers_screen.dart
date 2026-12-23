// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each

import 'dart:async';

import 'package:flutter/material.dart';

import '../services/admin_customer_service.dart';

class AdminCustomersScreen extends StatefulWidget {
  const AdminCustomersScreen({super.key});

  @override
  State<AdminCustomersScreen> createState() {
    return AdminCustomersScreenState();
  }
}

class AdminCustomersScreenState extends State<AdminCustomersScreen> {
  List<Map<String, dynamic>> customerArray = <Map<String, dynamic>>[];

  bool isLoading = true;
  String? errorMessage;
  String searchKeyword = '';

  TextEditingController searchController = TextEditingController();

  Timer? searchTimer;
  int requestNumber = 0;

  static const Color primaryColor = Color(0xFF7F164D);
  static const Color backgroundColor = Color(0xFFFFFAFC);

  @override
  void initState() {
    super.initState();
    loadCustomerArray();
  }

  @override
  void dispose() {
    searchTimer?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Future<void> loadCustomerArray() async {
    int currentRequest = ++requestNumber;

    if (mounted) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    try {
      List<Map<String, dynamic>> responseArray =
          await AdminCustomerService.getCustomerArray(
            searchKeyword: searchKeyword,
          );

      if (!mounted || currentRequest != requestNumber) {
        return;
      }

      setState(() {
        customerArray = responseArray;
        isLoading = false;
      });
    } catch (error) {
      if (!mounted || currentRequest != requestNumber) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void onSearchChanged(String value) {
    setState(() {
      searchKeyword = value.trim();
    });

    searchTimer?.cancel();

    searchTimer = Timer(const Duration(milliseconds: 400), loadCustomerArray);
  }

  void clearSearch() {
    searchTimer?.cancel();
    searchController.clear();

    setState(() {
      searchKeyword = '';
    });

    loadCustomerArray();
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

  Widget buildSearchSection() {
    return TextField(
      controller: searchController,
      onChanged: onSearchChanged,
      decoration: InputDecoration(
        hintText: 'Search customer name or mobile number',
        prefixIcon: const Icon(Icons.search, color: primaryColor),
        suffixIcon: searchKeyword.isNotEmpty
            ? IconButton(
                tooltip: 'Clear search',
                onPressed: clearSearch,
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

  Widget buildCustomerCard(Map<String, dynamic> customerItem) {
    String customerName =
        customerItem['userName']?.toString().trim().isNotEmpty == true
        ? customerItem['userName'].toString().trim()
        : 'Name not available';
    String mobileNumber = customerItem['mobileNumber']?.toString() ?? '';

    String registrationDate = formatDate(customerItem['createdAt']);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: backgroundColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE8D8E0)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: const Color(0xFFF7EAF2),
              child: const Icon(
                Icons.person_outline,
                color: primaryColor,
                size: 27,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customerName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: primaryColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.phone_outlined,
                        size: 15,
                        color: Colors.black54,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          mobileNumber.isEmpty
                              ? 'Mobile number unavailable'
                              : mobileNumber,
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 14,
                        color: Colors.black54,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Joined: $registrationDate',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildBody() {
    if (isLoading && customerArray.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: primaryColor),
      );
    }

    if (errorMessage != null && customerArray.isEmpty) {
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
                onPressed: loadCustomerArray,
                style: FilledButton.styleFrom(
                  backgroundColor: primaryColor,
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (customerArray.isEmpty) {
      return RefreshIndicator(
        onRefresh: loadCustomerArray,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 110),
            const Icon(
              Icons.people_outline,
              size: 60,
              color: Color(0xFFB99AAA),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                searchKeyword.isNotEmpty
                    ? 'No matching customers found.'
                    : 'No customers found.',
                style: const TextStyle(color: Colors.black54, fontSize: 15),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadCustomerArray,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: customerArray.length,
        itemBuilder: (context, index) {
          return buildCustomerCard(customerArray[index]);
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
          'Manage Customers',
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
            child: Row(
              children: [
                const Icon(Icons.people_outline, color: primaryColor, size: 20),
                const SizedBox(width: 8),
                Text(
                  'Customers: ${customerArray.length}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: primaryColor,
                  ),
                ),
                const Spacer(),
                if (isLoading && customerArray.isNotEmpty)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: primaryColor,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(child: buildBody()),
        ],
      ),
    );
  }
}

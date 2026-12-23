import 'package:flutter/material.dart';

import 'admin_product_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_stock_screen.dart';
import 'admin_customers_screen.dart';
import 'admin_performance_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFAFC),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: const Color(0xFFFFFAFC),
        foregroundColor: const Color(0xFF333033),
        elevation: 0,
        scrolledUnderElevation: 1,
        leading: IconButton(
          tooltip: 'Back to Profile',
          onPressed: () {
            Navigator.of(context).popUntil((route) {
              return route.isFirst;
            });
          },
          icon: const Icon(Icons.arrow_back),
        ),
        title: const SizedBox.shrink(),
        actions: const [],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Admin Dashboard',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w600,
                color: Color(0xFF791860),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Manage your StyleMart store from one place.',
              style: TextStyle(fontSize: 15, color: Color(0xFF806D77)),
            ),
            const SizedBox(height: 24),
            buildDashboardCard(
              icon: Icons.inventory_2_outlined,
              title: 'Manage Products',
              description: 'Add, view, update, and remove products.',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) {
                      return const AdminProductScreen();
                    },
                  ),
                );
              },
            ),
            buildDashboardCard(
              icon: Icons.warehouse_outlined,
              title: 'Manage Stock',
              description: 'Review available sizes and quantities.',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) {
                      return const AdminStockScreen();
                    },
                  ),
                );
              },
            ),
            buildDashboardCard(
              icon: Icons.receipt_long_outlined,
              title: 'Manage Orders',
              description: 'View orders and update their status.',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) {
                      return const AdminOrdersScreen();
                    },
                  ),
                );
              },
            ),
            buildDashboardCard(
              icon: Icons.analytics_outlined,
              title: 'Performance Report',
              description:
                  'View orders, revenue, top-selling products, and low stock.',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) {
                      return const AdminPerformanceScreen();
                    },
                  ),
                );
              },
            ),
            buildDashboardCard(
              icon: Icons.people_outline,
              title: 'Manage Customers',
              description: 'View and search registered customers.',
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) {
                      return const AdminCustomersScreen();
                    },
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget buildDashboardCard({
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      color: Colors.white,
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFF0E4EA)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: const Color(0xFFF4E5ED),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: const Color(0xFF7F164D), size: 28),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Color(0xFF791860),
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(description),
        ),
        trailing: const Icon(Icons.chevron_right, color: Color(0xFF791860)),
        onTap: onTap,
      ),
    );
  }
}

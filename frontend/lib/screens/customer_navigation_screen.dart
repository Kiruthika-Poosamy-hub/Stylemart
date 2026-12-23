// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each

import 'package:flutter/material.dart';

import 'home_screen.dart';
import 'wishlist_screen.dart';
import 'profile_screen.dart';

class CustomerNavigationScreen extends StatefulWidget {
  const CustomerNavigationScreen({super.key});

  @override
  State<CustomerNavigationScreen> createState() {
    return CustomerNavigationScreenState();
  }
}

class CustomerNavigationScreenState extends State<CustomerNavigationScreen> {
  int selectedIndex = 0;

  void selectTab(int index) {
    setState(() {
      selectedIndex = index;
    });

    if (index == 0) {
      HomeScreen.refreshProducts();
    }

    if (index == 1) {
      WishlistScreen.refreshWishlist();
    }
  }

  @override
  Widget build(BuildContext context) {
    List<Widget> screenArray = [
      const HomeScreen(),
      WishlistScreen(
        onBack: () {
          selectTab(0);
        },
      ),
      ProfileScreen(
        onBack: () {
          selectTab(0);
        },
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: selectedIndex, children: screenArray),
      bottomNavigationBar: NavigationBar(
        height: 68,
        selectedIndex: selectedIndex,
        onDestinationSelected: selectTab,
        backgroundColor: const Color(0xFFFFFAFC),
        indicatorColor: const Color(0xFFF7EAF2),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        elevation: 0,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined, size: 22),
            selectedIcon: Icon(Icons.home, size: 22, color: Color(0xFF791860)),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_border, size: 22),
            selectedIcon: Icon(
              Icons.favorite,
              size: 22,
              color: Color(0xFF791860),
            ),
            label: 'Wishlist',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline, size: 22),
            selectedIcon: Icon(
              Icons.person,
              size: 22,
              color: Color(0xFF791860),
            ),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

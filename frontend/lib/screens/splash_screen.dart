// ignore_for_file: prefer_final_locals

import 'package:flutter/material.dart';

import '../models/user_session.dart';
import '../services/socket_service.dart';
import 'login_screen.dart';
import 'customer_navigation_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() {
    return SplashScreenState();
  }
}

class SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    openInitialScreen();
  }

  Future<void> openInitialScreen() async {
    await Future.delayed(const Duration(seconds: 3));

    if (!mounted) {
      return;
    }

    String token = await UserSession.getToken() ?? '';

    if (!mounted) {
      return;
    }

    Widget initialScreen = const LoginScreen();

    if (token.isNotEmpty) {
      SocketService.connect();
      initialScreen = const CustomerNavigationScreen();
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute<void>(
        builder: (context) {
          return initialScreen;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFAFC),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Image.asset(
              'assets/images/splash_screen.png',
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}

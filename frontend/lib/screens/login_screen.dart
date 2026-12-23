// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each

import 'dart:developer' as developer;
import 'dart:async';

import 'package:flutter/material.dart';

import '../app/app_navigator.dart';
import '../services/auth_service.dart';
import '../services/socket_service.dart';
import '../models/user_session.dart';
import 'customer_navigation_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() {
    return LoginScreenState();
  }
}

class LoginScreenState extends State<LoginScreen> {
  GlobalKey<FormState> formKey = GlobalKey<FormState>();
  TextEditingController userNameController = TextEditingController();
  TextEditingController mobileController = TextEditingController();
  TextEditingController otpController = TextEditingController();

  bool isRegisterMode = false;
  bool isOtpMode = false;
  bool isLoading = false;
  int resendCooldownSeconds = 0;
  Timer? resendTimer;
  String submittedMobileNumber = '';
  String submittedAuthMode = 'login';
  @override
  void dispose() {
    resendTimer?.cancel();
    userNameController.dispose();
    mobileController.dispose();
    otpController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void startResendCooldown(int seconds) {
    resendTimer?.cancel();

    setState(() {
      resendCooldownSeconds = seconds;
    });

    resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (resendCooldownSeconds <= 1) {
        timer.cancel();

        setState(() {
          resendCooldownSeconds = 0;
        });

        return;
      }

      setState(() {
        resendCooldownSeconds--;
      });
    });
  }

  Future<void> requestOtp() async {
    if (!formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      submittedAuthMode = isRegisterMode ? 'register' : 'login';

      Map<String, dynamic> response = await AuthService.generateOtp(
        mobileNumber: mobileController.text.trim(),
        mode: submittedAuthMode,
      );

      if (!mounted) {
        return;
      }

      submittedMobileNumber = mobileController.text.trim();
      Map<String, dynamic> responseData =
          response['data'] is Map<String, dynamic>
          ? response['data'] as Map<String, dynamic>
          : <String, dynamic>{};

      setState(() {
        isOtpMode = true;
        otpController.clear();
      });

      int cooldown = responseData['resendCooldownSeconds'] is num
          ? (responseData['resendCooldownSeconds'] as num).toInt()
          : 30;

      startResendCooldown(cooldown);

      showMessage(
        responseData['message']?.toString() ??
            'OTP generated. Retrieve it from the admin SMS outbox.',
      );
    } catch (error) {
      showMessage(error.toString().replaceFirst('Exception: ', ''));
    }

    if (mounted) {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> resendOtp() async {
    if (isLoading || resendCooldownSeconds > 0) {
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      Map<String, dynamic> response = await AuthService.generateOtp(
        mobileNumber: submittedMobileNumber,
        mode: submittedAuthMode,
      );
      if (!mounted) {
        return;
      }

      Map<String, dynamic> responseData =
          response['data'] is Map<String, dynamic>
          ? response['data'] as Map<String, dynamic>
          : <String, dynamic>{};

      int cooldown = responseData['resendCooldownSeconds'] is num
          ? (responseData['resendCooldownSeconds'] as num).toInt()
          : 30;

      startResendCooldown(cooldown);

      otpController.clear();

      showMessage(
        responseData['message']?.toString() ?? 'A new OTP has been generated.',
      );
    } catch (error) {
      showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  Future<void> verifyOtp() async {
    String otpCode = otpController.text.trim();

    if (!RegExp(r'^[0-9]{6}$').hasMatch(otpCode)) {
      showMessage('Enter the 6-digit OTP.');
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      developer.log(
        'AUTH MODE: ${isRegisterMode ? 'register' : 'login'}',
        name: 'StyleMart.Login',
      );

      developer.log('MOBILE NUMBER submitted', name: 'StyleMart.Login');

      Map<String, dynamic> response = await AuthService.verifyOtp(
        mobileNumber: submittedMobileNumber,
        otpCode: otpCode,
        mode: isRegisterMode ? 'register' : 'login',
        userName: isRegisterMode ? userNameController.text.trim() : null,
      );

      if (!mounted) {
        return;
      }

      if (response['success'] != true) {
        showMessage(
          response['message']?.toString() ?? 'OTP verification failed.',
        );
        return;
      }

      Map<String, dynamic> responseData =
          response['data'] is Map<String, dynamic>
          ? response['data'] as Map<String, dynamic>
          : <String, dynamic>{};

      Map<String, dynamic> userData =
          responseData['user'] is Map<String, dynamic>
          ? responseData['user'] as Map<String, dynamic>
          : <String, dynamic>{};

      String token = responseData['token']?.toString() ?? '';
      String userId = userData['userId']?.toString() ?? '';
      String userName = userData['userName']?.toString() ?? '';
      String mobileNumber = userData['mobileNumber']?.toString() ?? '';
      dynamic rawRole = userData['roleArray'];
      List<String> roleArray = <String>[];

      if (rawRole is List) {
        for (dynamic roleValue in rawRole) {
          String roleName = roleValue.toString();

          if (roleName == 'admin' || roleName == 'user') {
            roleArray.add(roleName);
          }
        }
      }
      developer.log('LOGIN RESPONSE received', name: 'StyleMart.Login');

      developer.log('USER DATA received', name: 'StyleMart.Login');

      developer.log('USER ROLE ARRAY: $roleArray', name: 'StyleMart.Login');

      if (token.isEmpty ||
          userId.isEmpty ||
          mobileNumber.isEmpty ||
          roleArray.isEmpty ||
          (!roleArray.contains('admin') && !roleArray.contains('user'))) {
        showMessage('Login response is incomplete. Please try again.');
        return;
      }

      await UserSession.saveSession(
        token: token,
        userId: userId,
        userName: userName,
        mobileNumber: mobileNumber,
        roleArray: roleArray,
      );

      SocketService.connect();

      AppNavigator.isHandlingSessionExpiry = false;
      if (!mounted) {
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (context) {
            return const CustomerNavigationScreen();
          },
        ),
      );
    } catch (error) {
      showMessage(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  void returnToMobileEntry() {
    resendTimer?.cancel();

    setState(() {
      isOtpMode = false;
      resendCooldownSeconds = 0;
      otpController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFAFC),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 26,
                        vertical: 12,
                      ),
                      child: Form(
                        key: formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            buildBrandHeader(),
                            const SizedBox(height: 8),
                            buildHeading(),
                            const SizedBox(height: 8),
                            buildDescription(),
                            const SizedBox(height: 18),

                            if (!isOtpMode) ...[
                              buildModeSelector(),
                              const SizedBox(height: 18),

                              if (isRegisterMode) ...[
                                buildNameField(),
                                const SizedBox(height: 18),
                              ],

                              buildPhoneNumberField(),
                              const SizedBox(height: 18),
                              buildContinueButton(),
                              const SizedBox(height: 12),
                              buildTermsText(),
                            ],

                            if (isOtpMode) ...[
                              buildOtpField(),
                              const SizedBox(height: 24),
                              buildVerifyButton(),
                              const SizedBox(height: 16),
                              buildResendButton(),
                              const SizedBox(height: 12),

                              TextButton(
                                onPressed: isLoading
                                    ? null
                                    : returnToMobileEntry,
                                child: const Text(
                                  'Change mobile number',
                                  style: TextStyle(color: Color(0xFF7F164D)),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget buildBrandHeader() {
    double screenHeight = MediaQuery.sizeOf(context).height;
    double imageHeight = (screenHeight * 0.28).clamp(180.0, 260.0);

    return Center(
      child: SizedBox(
        width: double.infinity,
        height: imageHeight,
        child: Image.asset(
          'assets/images/splash_screen.png',
          fit: BoxFit.contain,
        ),
      ),
    );
  }

  Widget buildHeading() {
    String heading = 'Welcome back!';

    if (isOtpMode) {
      heading = 'Verify your mobile number';
    }

    if (isRegisterMode && !isOtpMode) {
      heading = 'Create your account';
    }

    return Text(
      heading,
      textAlign: TextAlign.start,
      style: const TextStyle(
        fontSize: 27,
        fontWeight: FontWeight.bold,
        color: Color(0xFF561153),
      ),
    );
  }

  Widget buildDescription() {
    String description = 'Sign in to explore your favourite styles.';

    if (isRegisterMode && !isOtpMode) {
      description = 'Join StyleMart and discover styles you will love.';
    }

    if (isOtpMode) {
      description = 'Enter the 6-digit OTP for +91 $submittedMobileNumber.';
    }

    return Text(
      description,
      textAlign: TextAlign.start,
      style: const TextStyle(
        fontSize: 15,
        height: 1.5,
        color: Color(0xFF806D77),
      ),
    );
  }

  Widget buildModeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF7EAF2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          buildModeButton(label: 'Login', registerMode: false),
          buildModeButton(label: 'Register', registerMode: true),
        ],
      ),
    );
  }

  Widget buildModeButton({required String label, required bool registerMode}) {
    bool isSelected = isRegisterMode == registerMode;

    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        margin: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF561153).withValues(alpha: 0.08),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : [],
        ),
        child: TextButton(
          onPressed: isLoading
              ? null
              : () {
                  setState(() {
                    isRegisterMode = registerMode;
                  });
                  formKey.currentState?.reset();
                },
          style: TextButton.styleFrom(
            foregroundColor: isSelected
                ? const Color(0xFFB51E70)
                : const Color(0xFF7F164D),
            minimumSize: const Size(double.infinity, 48),
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(11),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget buildNameField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Full name',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF7F164D),
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: userNameController,
          keyboardType: TextInputType.name,
          textCapitalization: TextCapitalization.words,
          decoration: buildInputDecoration(
            hintText: 'Enter your full name',
            prefixIcon: const Icon(Icons.person_outline),
          ),
          validator: (value) {
            String name = value?.trim() ?? '';

            if (isRegisterMode && name.isEmpty) {
              return 'Please enter your full name';
            }

            if (isRegisterMode && name.length < 2) {
              return 'Name must contain at least 2 characters';
            }

            return null;
          },
        ),
      ],
    );
  }

  Widget buildPhoneNumberField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Mobile number',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF7F164D),
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: mobileController,
          keyboardType: TextInputType.phone,
          maxLength: 10,
          decoration: buildInputDecoration(
            hintText: 'Enter 10-digit mobile number',
            counterText: '',
            prefixIcon: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                widthFactor: 1,
                child: Text(
                  '+91',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            prefixIconConstraints: const BoxConstraints(minWidth: 64),
          ),
          validator: (value) {
            String mobileNumber = value?.trim() ?? '';

            if (!RegExp(r'^[0-9]{10}$').hasMatch(mobileNumber)) {
              return 'Enter a valid 10-digit mobile number';
            }

            return null;
          },
        ),
      ],
    );
  }

  Widget buildOtpField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '6-digit OTP',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF7F164D),
          ),
        ),
        const SizedBox(height: 10),
        TextFormField(
          controller: otpController,
          keyboardType: TextInputType.number,
          maxLength: 6,
          autofocus: true,
          decoration: buildInputDecoration(
            hintText: 'Enter OTP',
            prefixIcon: const Icon(Icons.lock_outline),
            counterText: '',
          ),
        ),
      ],
    );
  }

  Widget buildContinueButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: isLoading ? null : requestOtp,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFB51E70),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Text(
                isRegisterMode ? 'Register' : 'Continue to Login',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
      ),
    );
  }

  Widget buildVerifyButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton(
        onPressed: isLoading ? null : verifyOtp,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFFB51E70),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Text(
                'Verify OTP',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
      ),
    );
  }

  Widget buildResendButton() {
    return TextButton(
      onPressed: isLoading || resendCooldownSeconds > 0 ? null : resendOtp,
      style: TextButton.styleFrom(
        foregroundColor: const Color(0xFF7F164D),
        backgroundColor: const Color(0xFFF7EAF2),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(
        resendCooldownSeconds > 0
            ? 'Resend OTP in ${resendCooldownSeconds}s'
            : 'Resend OTP',
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }

  InputDecoration buildInputDecoration({
    required String hintText,
    Widget? prefixIcon,
    String? counterText,
    BoxConstraints? prefixIconConstraints,
  }) {
    return InputDecoration(
      hintText: hintText,
      counterText: counterText,
      prefixIcon: prefixIcon,
      prefixIconConstraints: prefixIconConstraints,
      filled: true,
      fillColor: const Color(0xFFFFF5FA),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE8D8E0)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE8D8E0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFB51E70), width: 1.5),
      ),
    );
  }

  Widget buildTermsText() {
    return const Center(
      child: Text(
        'By continuing, you agree to our Terms of Service\nand Privacy Policy.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12, height: 1.6, color: Color(0xFF8B7B83)),
      ),
    );
  }
}

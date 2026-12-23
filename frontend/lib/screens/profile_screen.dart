// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each, must_be_immutable

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config/api_config.dart';
import '../models/user_session.dart';
import '../services/profile_service.dart';
import '../services/socket_service.dart';
import 'admin_dashboard_screen.dart';
import 'login_screen.dart';
import 'orders_screen.dart';

class ProfileScreen extends StatefulWidget {
  ProfileScreen({super.key, required this.onBack});

  VoidCallback onBack;

  @override
  State<ProfileScreen> createState() {
    return ProfileScreenState();
  }
}

class ProfileScreenState extends State<ProfileScreen> {
  String userName = 'Loading...';
  String mobileNumber = '';
  String profilePictureUrl = '';
  String street = '';
  String city = '';
  String pinCode = '';

  List<String> roleArray = <String>[];

  bool isLoading = true;
  bool isEditing = false;
  bool isSaving = false;
  bool isUploadingPicture = false;

  ImagePicker imagePicker = ImagePicker();

  TextEditingController userNameController = TextEditingController();
  TextEditingController streetController = TextEditingController();
  TextEditingController cityController = TextEditingController();
  TextEditingController pinCodeController = TextEditingController();

  static const Color primaryColor = Color(0xFFB51E70);
  static const Color backgroundColor = Color(0xFFFFFAFC);
  static const Color textColor = Color(0xFF791860);

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  @override
  void dispose() {
    userNameController.dispose();
    streetController.dispose();
    cityController.dispose();
    pinCodeController.dispose();
    super.dispose();
  }

  Future<void> loadProfile() async {
    String? savedUserName = await UserSession.getUserName();
    String? savedMobileNumber = await UserSession.getMobileNumber();
    List<String> savedRoleArray =
        await UserSession.getRoleArray() ?? <String>[];

    String loadedUserName = savedUserName?.isNotEmpty == true
        ? savedUserName!
        : 'StyleMart Customer';
    String loadedProfilePictureUrl = '';
    String loadedStreet = '';
    String loadedCity = '';
    String loadedPinCode = '';

    try {
      Map<String, dynamic> profileData = await ProfileService.getUserProfile();

      dynamic serverUserName = profileData['userName'];
      dynamic serverPictureUrl = profileData['profilePictureUrl'];
      debugPrint('PROFILE API PICTURE URL: $serverPictureUrl');
      dynamic addressData = profileData['deliveryAddress'];

      if (serverUserName is String && serverUserName.isNotEmpty) {
        loadedUserName = serverUserName;
      }

      if (serverPictureUrl is String) {
        loadedProfilePictureUrl = serverPictureUrl;
      }

      if (addressData is Map<String, dynamic>) {
        loadedStreet = addressData['street']?.toString() ?? '';
        loadedCity = addressData['city']?.toString() ?? '';
        loadedPinCode = addressData['pinCode']?.toString() ?? '';
      }
    } catch (error) {
      debugPrint('Profile loading failed: $error');
    }

    if (!mounted) {
      return;
    }

    setState(() {
      userName = loadedUserName;
      mobileNumber = savedMobileNumber ?? '';
      roleArray = savedRoleArray;
      profilePictureUrl = loadedProfilePictureUrl;
      street = loadedStreet;
      city = loadedCity;
      pinCode = loadedPinCode;
      isLoading = false;
    });
  }

  void startEditing() {
    userNameController.text = userName;
    streetController.text = street;
    cityController.text = city;
    pinCodeController.text = pinCode;

    setState(() {
      isEditing = true;
    });
  }

  void cancelEditing() {
    setState(() {
      isEditing = false;
    });
  }

  Future<void> saveProfile() async {
    String updatedName = userNameController.text.trim();
    String updatedStreet = streetController.text.trim();
    String updatedCity = cityController.text.trim();
    String updatedPinCode = pinCodeController.text.trim();

    if (updatedName.isEmpty) {
      showMessage('Please enter your name.');
      return;
    }

    if (updatedName.length > 50) {
      showMessage('Name cannot exceed 50 characters.');
      return;
    }

    bool hasAddress =
        updatedStreet.isNotEmpty ||
        updatedCity.isNotEmpty ||
        updatedPinCode.isNotEmpty;

    if (hasAddress) {
      if (updatedStreet.isEmpty ||
          updatedCity.isEmpty ||
          updatedPinCode.isEmpty) {
        showMessage('Please complete all delivery address fields.');
        return;
      }

      if (updatedStreet.length > 200) {
        showMessage('Street or area cannot exceed 200 characters.');
        return;
      }

      if (updatedCity.length > 100) {
        showMessage('City cannot exceed 100 characters.');
        return;
      }

      if (!RegExp(r'^[0-9]{6}$').hasMatch(updatedPinCode)) {
        showMessage('Please enter a valid 6-digit PIN code.');
        return;
      }
    }

    setState(() {
      isSaving = true;
    });

    try {
      Map<String, dynamic>? deliveryAddress;

      if (hasAddress) {
        deliveryAddress = <String, dynamic>{
          'street': updatedStreet,
          'city': updatedCity,
          'pinCode': updatedPinCode,
        };
      }

      Map<String, dynamic> updatedProfile =
          await ProfileService.updateUserProfile(
            userName: updatedName,
            deliveryAddress: deliveryAddress,
          );

      String savedName = updatedProfile['userName']?.toString() ?? updatedName;

      dynamic savedAddress = updatedProfile['deliveryAddress'];

      if (savedAddress is Map<String, dynamic>) {
        updatedStreet = savedAddress['street']?.toString() ?? '';
        updatedCity = savedAddress['city']?.toString() ?? '';
        updatedPinCode = savedAddress['pinCode']?.toString() ?? '';
      }

      String? token = await UserSession.getToken();
      String? userId = await UserSession.getUserId();

      if (token != null && userId != null) {
        await UserSession.saveSession(
          token: token,
          userId: userId,
          userName: savedName,
          mobileNumber: mobileNumber,
          roleArray: roleArray,
        );
      }

      if (!mounted) {
        return;
      }

      setState(() {
        userName = savedName;
        street = updatedStreet;
        city = updatedCity;
        pinCode = updatedPinCode;
        isEditing = false;
        isSaving = false;
      });

      showMessage('Profile updated successfully.');
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isSaving = false;
      });

      showMessage(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> uploadProfilePicture() async {
    if (isUploadingPicture) {
      return;
    }

    try {
      XFile? selectedImage = await imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 70,
      );

      if (selectedImage == null || !mounted) {
        return;
      }

      setState(() {
        isUploadingPicture = true;
      });

      String uploadedPictureUrl = await ProfileService.uploadProfilePicture(
        filePath: selectedImage.path,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        profilePictureUrl = uploadedPictureUrl;
        isUploadingPicture = false;
      });

      showMessage('Profile picture updated successfully.');
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isUploadingPicture = false;
      });

      showMessage(error.toString().replaceFirst('Exception: ', ''));
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> openAdminAccess() async {
    List<String> savedRoleArray =
        await UserSession.getRoleArray() ?? <String>[];

    if (!mounted) {
      return;
    }

    if (!savedRoleArray.contains('admin')) {
      showMessage('Admin access is not available for this account.');
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) {
          return const AdminDashboardScreen();
        },
      ),
    );
  }

  void openOrders() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) {
          return const OrdersScreen();
        },
      ),
    );
  }

  Future<void> logout() async {
    SocketService.disconnect();

    await UserSession.clearSession();

    if (!mounted) {
      return;
    }

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (context) {
          return const LoginScreen();
        },
      ),
      (route) {
        return false;
      },
    );
  }

  String getProfilePictureUrl() {
    if (profilePictureUrl.isEmpty) {
      return '';
    }

    if (profilePictureUrl.startsWith('http')) {
      return profilePictureUrl;
    }
    debugPrint(
      'PROFILE IMAGE URL: ${Uri.parse(ApiConfig.baseUrl).origin + profilePictureUrl}',
    );
    return Uri.parse(ApiConfig.baseUrl).origin + profilePictureUrl;
  }

  String getDeliveryAddress() {
    List<String> addressPartArray = <String>[];

    if (street.isNotEmpty) {
      addressPartArray.add(street);
    }

    if (city.isNotEmpty) {
      addressPartArray.add(city);
    }

    if (pinCode.isNotEmpty) {
      addressPartArray.add(pinCode);
    }

    if (addressPartArray.isEmpty) {
      return 'No delivery address saved';
    }

    return addressPartArray.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Back to Home',
          onPressed: widget.onBack,
          icon: const Icon(Icons.arrow_back),
        ),
        backgroundColor: backgroundColor,
        foregroundColor: const Color(0xFF333033),
        elevation: 0,
        scrolledUnderElevation: 1,
        title: const Text(
          'My Profile',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          if (!isLoading && !isEditing)
            IconButton(
              tooltip: 'Edit Profile',
              onPressed: startEditing,
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),

      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: primaryColor))
          : Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: SingleChildScrollView(
                physics: isEditing
                    ? const ClampingScrollPhysics()
                    : const NeverScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Stack(
                          children: [
                            CircleAvatar(
                              radius: 43,
                              backgroundColor: const Color(0xFFF7EAF2),
                              backgroundImage: profilePictureUrl.isNotEmpty
                                  ? NetworkImage(getProfilePictureUrl())
                                  : null,
                              child: profilePictureUrl.isEmpty
                                  ? const Icon(
                                      Icons.person_outline,
                                      size: 48,
                                      color: textColor,
                                    )
                                  : null,
                            ),
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Material(
                                color: primaryColor,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: uploadProfilePicture,
                                  child: Padding(
                                    padding: const EdgeInsets.all(7),
                                    child: isUploadingPicture
                                        ? const SizedBox(
                                            width: 17,
                                            height: 17,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.camera_alt_outlined,
                                            size: 17,
                                            color: Colors.white,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                userName,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                mobileNumber.isEmpty
                                    ? 'Mobile number unavailable'
                                    : '+91 $mobileNumber',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF806D77),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                roleArray.contains('admin')
                                    ? 'Administrator'
                                    : 'StyleMart Customer',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF806D77),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (isEditing) ...[
                      buildSectionTitle('Edit Profile'),
                      buildInputField(
                        controller: userNameController,
                        label: 'Full name',
                        icon: Icons.person_outline,
                        maxLength: 50,
                      ),
                      const SizedBox(height: 10),
                      buildSectionTitle('Delivery Address'),
                      buildInputField(
                        controller: streetController,
                        label: 'Street / Area',
                        icon: Icons.location_on_outlined,
                        maxLength: 200,
                      ),
                      const SizedBox(height: 10),
                      buildInputField(
                        controller: cityController,
                        label: 'City',
                        icon: Icons.location_city_outlined,
                        maxLength: 100,
                      ),
                      const SizedBox(height: 10),
                      buildInputField(
                        controller: pinCodeController,
                        label: 'PIN code',
                        icon: Icons.markunread_mailbox_outlined,
                        keyboardType: TextInputType.number,
                        maxLength: 6,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: isSaving ? null : cancelEditing,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: textColor,
                                minimumSize: const Size(double.infinity, 48),
                                side: const BorderSide(
                                  color: Color(0xFFE8D8E0),
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: const Text('Cancel'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: isSaving ? null : saveProfile,
                              style: FilledButton.styleFrom(
                                backgroundColor: primaryColor,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(double.infinity, 48),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: isSaving
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Save Changes'),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (!isEditing) ...[
                      buildProfileTile(
                        icon: Icons.person_outline,
                        title: 'Full name',
                        value: userName,
                      ),
                      buildProfileTile(
                        icon: Icons.phone_outlined,
                        title: 'Mobile number',
                        value: mobileNumber.isEmpty
                            ? 'Not available'
                            : '+91 $mobileNumber',
                      ),
                      buildProfileTile(
                        icon: Icons.verified_user_outlined,
                        title: 'Account type',
                        value: roleArray.contains('admin')
                            ? 'Admin'
                            : 'Customer',
                      ),
                      buildProfileTile(
                        icon: Icons.location_on_outlined,
                        title: 'Delivery address',
                        value: getDeliveryAddress(),
                      ),
                      const SizedBox(height: 4),
                      buildNavigationTile(
                        icon: Icons.receipt_long_outlined,
                        title: 'My Orders',
                        subtitle: 'View and manage your orders',
                        onTap: openOrders,
                      ),
                      if (roleArray.contains('admin')) ...[
                        const SizedBox(height: 8),
                        buildNavigationTile(
                          icon: Icons.admin_panel_settings_outlined,
                          title: 'Admin Access',
                          subtitle: 'Manage products, pictures and stock',
                          onTap: openAdminAccess,
                        ),
                      ],
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 46,
                        child: FilledButton.icon(
                          onPressed: logout,
                          icon: const Icon(Icons.logout),
                          label: const Text('Logout'),
                          style: FilledButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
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
            ),
    );
  }

  Widget buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }

  Widget buildInputField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int? maxLength,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      maxLength: maxLength,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        counterText: '',
        labelText: label,
        prefixIcon: Icon(icon, color: primaryColor),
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
    );
  }

  Widget buildNavigationTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: EdgeInsets.zero,
      color: const Color(0xFFFFFAFC),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE8D8E0)),
      ),
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFF7EAF2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: textColor, size: 26),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, color: textColor),
        ),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Widget buildProfileTile({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: const Color(0xFFFFFAFC),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE8D8E0)),
      ),
      child: ListTile(
        dense: true,
        visualDensity: const VisualDensity(vertical: -1),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        leading: Icon(icon, color: primaryColor),
        title: Text(
          title,
          style: const TextStyle(fontSize: 12, color: Color(0xFF806D77)),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: Color(0xFF51434A),
            ),
          ),
        ),
      ),
    );
  }
}

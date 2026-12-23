// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../providers/cart_provider.dart';
import '../services/product_service.dart';
import 'checkout_screen.dart';
import 'home_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() {
    return CartScreenState();
  }
}

class CartScreenState extends State<CartScreen> {
  List<Map<String, dynamic>> productArray = <Map<String, dynamic>>[];
  bool isProductLoading = true;
  String productErrorMessage = '';

  CartProvider get cartProvider {
    return context.read<CartProvider>();
  }

  bool get isLoading {
    return cartProvider.isLoading || isProductLoading;
  }

  String get errorMessage {
    if (cartProvider.errorMessage.isNotEmpty) {
      return cartProvider.errorMessage;
    }

    return productErrorMessage;
  }

  List<Map<String, dynamic>> get itemArray {
    return cartProvider.itemArray;
  }

  num get totalPrice {
    return cartProvider.totalPrice;
  }

  int get totalQuantity {
    return cartProvider.totalQuantity;
  }

  Set<String> get updatingItemSet {
    return cartProvider.updatingItemSet;
  }

  @override
  void initState() {
    super.initState();
    loadCart();
  }

  Future<void> loadCart() async {
    await cartProvider.loadCart();

    try {
      List<Map<String, dynamic>> fetchedProductArray =
          await ProductService.getProductArray();

      if (!mounted) {
        return;
      }

      setState(() {
        productArray = fetchedProductArray;
        productErrorMessage = '';
        isProductLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        productErrorMessage = error.toString().replaceFirst('Exception: ', '');
        isProductLoading = false;
      });
    }
  }

  String getItemKey(Map<String, dynamic> item) {
    return cartProvider.getItemKey(item);
  }

  Map<String, dynamic>? getProductForItem(Map<String, dynamic> item) {
    String productId = (item['productId'] ?? '').toString();

    for (Map<String, dynamic> product in productArray) {
      if ((product['productId'] ?? '').toString() == productId) {
        return product;
      }
    }

    return null;
  }

  Widget buildCartProductImage(Map<String, dynamic> item) {
    Map<String, dynamic>? product = getProductForItem(item);

    dynamic pictureValue = item['pictureArray'];
    dynamic productPictureValue = product?['pictureArray'];

    List<dynamic> pictureArray = <dynamic>[];

    if (pictureValue is List && pictureValue.isNotEmpty) {
      pictureArray = pictureValue;
    }

    if (pictureArray.isEmpty &&
        productPictureValue is List &&
        productPictureValue.isNotEmpty) {
      pictureArray = productPictureValue;
    }

    if (pictureArray.isEmpty) {
      return const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 38,
          color: Color(0xFFB51E70),
        ),
      );
    }

    String picturePath = pictureArray.first.toString();

    if (picturePath.startsWith('assets/')) {
      return Image.asset(
        picturePath,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) {
          return const Center(
            child: Icon(
              Icons.broken_image_outlined,
              size: 34,
              color: Color(0xFFB51E70),
            ),
          );
        },
      );
    }

    String imageUrl = picturePath;

    if (!picturePath.startsWith('http://') &&
        !picturePath.startsWith('https://')) {
      String normalizedPicturePath = picturePath.startsWith('/')
          ? picturePath
          : '/$picturePath';

      imageUrl = '${ApiConfig.baseUrl}$normalizedPicturePath';
    }

    return Image.network(
      imageUrl,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return const Center(
          child: Icon(
            Icons.broken_image_outlined,
            size: 34,
            color: Color(0xFFB51E70),
          ),
        );
      },
    );
  }

  Future<void> changeQuantity(
    Map<String, dynamic> item,
    int newQuantity,
  ) async {
    if (newQuantity < 1) {
      return;
    }

    String productId = (item['productId'] ?? '').toString();
    String size = (item['size'] ?? '').toString();
    String itemKey = getItemKey(item);

    if (productId.isEmpty || updatingItemSet.contains(itemKey)) {
      return;
    }

    try {
      await cartProvider.updateCartItem(
        productId: productId,
        size: size,
        quantity: newQuantity,
      );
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
    }
  }

  Future<void> removeCartItem(Map<String, dynamic> item) async {
    String productId = (item['productId'] ?? '').toString();
    String size = (item['size'] ?? '').toString();
    String itemKey = getItemKey(item);

    if (productId.isEmpty || updatingItemSet.contains(itemKey)) {
      return;
    }

    try {
      await cartProvider.removeFromCart(productId: productId, size: size);

      await HomeScreen.refreshWishlist();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Item removed from cart')));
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
    }
  }

  Future<void> buyCartItemNow(Map<String, dynamic> item) async {
    String productId = (item['productId'] ?? '').toString();
    String itemKey = getItemKey(item);

    if (productId.isEmpty || updatingItemSet.contains(itemKey)) {
      return;
    }

    bool? orderPlaced = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) {
          return CheckoutScreen(
            itemArray: <Map<String, dynamic>>[item],
            isCartCheckout: false,
          );
        },
      ),
    );

    if (orderPlaced == true && mounted) {
      await removeCartItem(item);
    }
  }

  Future<void> proceedToCheckout() async {
    if (itemArray.isEmpty) {
      return;
    }

    bool? orderPlaced = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (context) {
          return CheckoutScreen(itemArray: itemArray, isCartCheckout: true);
        },
      ),
    );

    if (orderPlaced == true && mounted) {
      await loadCart();
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<CartProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFFFFAFC),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFFAFC),
        foregroundColor: const Color(0xFF333033),
        elevation: 0,
        scrolledUnderElevation: 1,
        title: const Text(
          'My Cart',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: SafeArea(child: buildCartContent()),
      bottomNavigationBar:
          isLoading || errorMessage.isNotEmpty || itemArray.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                decoration: const BoxDecoration(
                  color: Color(0xFFFFFAFC),
                  border: Border(top: BorderSide(color: Color(0xFFE8D8E0))),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Items ($totalQuantity)',
                          style: const TextStyle(color: Color(0xFF806D77)),
                        ),
                        Text(
                          '₹${totalPrice.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF7F164D),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: proceedToCheckout,
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFB51E70),
                          foregroundColor: Colors.white,
                          minimumSize: const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Proceed to Checkout'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget buildCartContent() {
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
              ElevatedButton(
                onPressed: loadCart,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    if (itemArray.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.shopping_cart_outlined,
                size: 76,
                color: Color(0xFFB51E70),
              ),
              const SizedBox(height: 16),
              const Text(
                'Your cart is empty',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF7F164D),
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Explore products and add your favourites here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFF806D77)),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB51E70),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Continue Shopping'),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: itemArray.length,
      separatorBuilder: (BuildContext context, int index) {
        return const SizedBox(height: 12);
      },
      itemBuilder: (BuildContext context, int index) {
        return buildCartItem(itemArray[index]);
      },
    );
  }

  Widget buildCartItem(Map<String, dynamic> item) {
    String name = (item['productName'] ?? 'Product').toString();
    String size = (item['size'] ?? '').toString();
    String itemKey = getItemKey(item);
    dynamic priceValue = item['price'];
    dynamic quantityValue = item['quantity'];
    num price = priceValue is num ? priceValue : 0;
    int quantity = quantityValue is num ? quantityValue.toInt() : 1;
    dynamic subtotalValue = item['subtotal'];
    num subtotal = subtotalValue is num ? subtotalValue : price * quantity;
    bool isUpdating = updatingItemSet.contains(itemKey);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFF0E4EA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 76,
                height: 84,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7EAF2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: buildCartProductImage(item),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF7F164D),
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 32,
                          height: 32,
                          child: IconButton(
                            padding: EdgeInsets.zero,
                            tooltip: 'Remove from cart',
                            onPressed: isUpdating
                                ? null
                                : () {
                                    removeCartItem(item);
                                  },
                            icon: const Icon(Icons.delete_outline, size: 20),
                            color: Colors.red,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Size: $size',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF806D77),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '₹${price.toStringAsFixed(2)} each',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Subtotal: ₹${subtotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 4, thickness: 0.7),
          Row(
            children: [
              const Text(
                'Quantity',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Decrease quantity',
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                onPressed: isUpdating || quantity <= 1
                    ? null
                    : () {
                        changeQuantity(item, quantity - 1);
                      },
                icon: const Icon(Icons.remove_circle_outline, size: 21),
                color: const Color(0xFFB51E70),
              ),
              SizedBox(
                width: 24,
                child: Center(
                  child: isUpdating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Color(0xFFB51E70),
                          ),
                        )
                      : Text(
                          '$quantity',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              IconButton(
                tooltip: 'Increase quantity',
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
                onPressed: isUpdating
                    ? null
                    : () {
                        changeQuantity(item, quantity + 1);
                      },
                icon: const Icon(Icons.add_circle_outline, size: 21),
                color: const Color(0xFFB51E70),
              ),
            ],
          ),
          const SizedBox(height: 0),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: isUpdating
                  ? null
                  : () {
                      buyCartItemNow(item);
                    },
              icon: const Icon(Icons.flash_on, size: 18),
              label: const Text('Buy Now'),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF791860),
                side: const BorderSide(color: Color(0xFFB51E70)),
                minimumSize: const Size(0, 40),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

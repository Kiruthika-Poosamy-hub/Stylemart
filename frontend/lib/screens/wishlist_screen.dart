// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each, must_be_immutable

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/api_config.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';
import 'cart_screen.dart';

class WishlistScreen extends StatefulWidget {
  WishlistScreen({super.key, required this.onBack});

  VoidCallback onBack;

  static WishlistScreenState? instance;

  static void refreshWishlist() {
    instance?.loadWishlistArray();
  }

  @override
  WishlistScreenState createState() {
    return WishlistScreenState();
  }
}

class WishlistScreenState extends State<WishlistScreen> {
  @override
  void initState() {
    super.initState();
    WishlistScreen.instance = this;
    context.read<WishlistProvider>().loadWishlist();
  }

  @override
  void dispose() {
    if (WishlistScreen.instance == this) {
      WishlistScreen.instance = null;
    }
    super.dispose();
  }

  Future<void> loadWishlistArray() async {
    await context.read<WishlistProvider>().loadWishlist();
  }

  String getWishlistKey(Map<String, dynamic> item) {
    return context.read<WishlistProvider>().getWishlistKey(item);
  }

  Future<void> openCart() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) {
          return const CartScreen();
        },
      ),
    );
  }

  Future<void> removeWishlistItem(Map<String, dynamic> item) async {
    String productId = (item['productId'] ?? '').toString();
    String size = (item['size'] ?? '').toString();

    if (productId.isEmpty || size.isEmpty) {
      return;
    }

    try {
      await context.read<WishlistProvider>().removeWishlistItem(
        productId: productId,
        size: size,
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Removed from wishlist')));
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not remove this product.')),
      );
    }
  }

  Future<void> moveWishlistItemToCart(Map<String, dynamic> item) async {
    String productId = (item['productId'] ?? '').toString();
    String size = (item['size'] ?? '').toString();

    if (productId.isEmpty || size.isEmpty) {
      return;
    }

    CartProvider cartProvider = context.read<CartProvider>();

    try {
      await context.read<WishlistProvider>().moveWishlistItemToCart(
        productId: productId,
        size: size,
        quantity: 1,
      );

      await cartProvider.loadCart();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product moved to cart'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not move product to cart.')),
      );
    }
  }

  Widget buildEmptyWishlist() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: const Color(0xFFF7EAF2),
                borderRadius: BorderRadius.circular(56),
              ),
              child: const Icon(
                Icons.favorite_border,
                size: 56,
                color: Color(0xFFB51E70),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Your wishlist is waiting!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w600,
                color: Color(0xFF791860),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Save your favourite dresses and slippers here '
              'so you can find them easily later.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                height: 1.5,
                color: Color(0xFF806D77),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    WishlistProvider wishlistProvider = context.watch<WishlistProvider>();

    List<Map<String, dynamic>> wishlistArray = wishlistProvider.itemArray;

    return Scaffold(
      backgroundColor: const Color(0xFFFFFAFC),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: 'Back to Home',
          onPressed: widget.onBack,
          icon: const Icon(Icons.arrow_back),
        ),
        backgroundColor: const Color(0xFFFFFAFC),
        foregroundColor: const Color(0xFF333033),
        elevation: 0,
        scrolledUnderElevation: 1,
        title: const Text(
          'My Wishlist',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: 'Open cart',
            onPressed: openCart,
            icon: const Icon(Icons.shopping_cart_outlined),
          ),
        ],
      ),
      body: Builder(
        builder: (BuildContext context) {
          if (wishlistProvider.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFB51E70)),
            );
          }

          if (wishlistProvider.errorMessage.isNotEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(wishlistProvider.errorMessage),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: loadWishlistArray,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFB51E70),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(120, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            );
          }

          if (wishlistArray.isEmpty) {
            return buildEmptyWishlist();
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: wishlistArray.length,
            separatorBuilder: (BuildContext context, int index) {
              return const SizedBox(height: 12);
            },
            itemBuilder: (BuildContext context, int index) {
              Map<String, dynamic> item = wishlistArray[index];

              String itemKey = getWishlistKey(item);
              String name = (item['productName'] ?? 'Product').toString();
              String category = (item['category'] ?? '').toString();
              String picturePath = (item['picture'] ?? '').toString();

              String picture = picturePath;

              if (picturePath.isNotEmpty &&
                  !picturePath.startsWith('http://') &&
                  !picturePath.startsWith('https://')) {
                String normalizedPath = picturePath.startsWith('/')
                    ? picturePath
                    : '/$picturePath';

                picture = '${ApiConfig.baseUrl}$normalizedPath';
              }

              String size = (item['size'] ?? '').toString();
              dynamic priceValue = item['price'];
              num price = priceValue is num ? priceValue : 0;
              bool inStock = item['inStock'] == true;
              bool isMoving = wishlistProvider.updatingKeySet.contains(itemKey);

              return Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFAFC),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFE8D8E0)),
                  boxShadow: const [],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 96,
                        height: 112,
                        child: picture.isEmpty
                            ? Container(
                                color: const Color(0xFFF7EAF2),
                                child: const Icon(
                                  Icons.shopping_bag_outlined,
                                  color: Color(0xFFB51E70),
                                  size: 36,
                                ),
                              )
                            : Image.network(
                                picture,
                                fit: BoxFit.cover,
                                errorBuilder:
                                    (
                                      BuildContext context,
                                      Object error,
                                      StackTrace? stackTrace,
                                    ) {
                                      return Container(
                                        color: const Color(0xFFF7EAF2),
                                        child: const Icon(
                                          Icons.shopping_bag_outlined,
                                          color: Color(0xFFB51E70),
                                          size: 36,
                                        ),
                                      );
                                    },
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF791860),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            category == 'dress' ? 'Dress' : 'Slippers',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF806D77),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Size: $size',
                            style: const TextStyle(fontSize: 12),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '₹${price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF791860),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: inStock && !isMoving
                                      ? () {
                                          moveWishlistItemToCart(item);
                                        }
                                      : null,
                                  icon: isMoving
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.shopping_cart_outlined,
                                          size: 16,
                                        ),
                                  label: Text(
                                    isMoving ? 'Adding...' : 'Add to Cart',
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFB51E70),
                                    foregroundColor: Colors.white,
                                    minimumSize: const Size(0, 40),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove from wishlist',
                                onPressed: isMoving
                                    ? null
                                    : () {
                                        removeWishlistItem(item);
                                      },
                                style: IconButton.styleFrom(
                                  foregroundColor: const Color(0xFF791860),
                                  backgroundColor: const Color(0xFFF7EAF2),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                          if (!inStock)
                            const Text(
                              'Currently out of stock',
                              style: TextStyle(color: Colors.red, fontSize: 12),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

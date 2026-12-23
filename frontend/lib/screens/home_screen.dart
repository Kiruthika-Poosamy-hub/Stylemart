// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each

import 'package:flutter/material.dart';

import 'dart:async';
import 'dart:developer';

import '../config/api_config.dart';
import '../models/user_session.dart';
import '../services/product_service.dart';
import '../services/review_service.dart';
import 'cart_screen.dart';
import 'checkout_screen.dart';

import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  static Future<void> refreshWishlist() async {
    await HomeScreenState.refreshWishlist();
  }

  static Future<void> refreshProducts() async {
    await HomeScreenState.refreshProducts();
  }

  @override
  State<HomeScreen> createState() {
    return HomeScreenState();
  }
}

class HomeScreenState extends State<HomeScreen> {
  String selectedGender = '';
  static HomeScreenState? instance;

  static Future<void> refreshWishlist() async {
    if (instance != null) {
      await instance!.loadWishlistArray();
    }
  }

  static Future<void> refreshProducts() async {
    if (instance != null) {
      await instance!.refreshLoadedProducts();
    }
  }

  String selectedCategory = '';
  String selectedPriceRange = '';
  String searchKeyword = '';
  List<Map<String, dynamic>> productArray = [];
  bool isLoading = true;
  bool isLoadingMore = false;
  bool hasMoreProducts = true;
  String errorMessage = '';

  int currentPage = 1;
  int totalProducts = 0;
  int productRequestId = 0;

  static const int productPageSize = 20;

  TextEditingController searchController = TextEditingController();
  ScrollController productScrollController = ScrollController();
  Timer? searchDebounceTimer;

  @override
  void initState() {
    super.initState();
    instance = this;
    productScrollController.addListener(handleProductScroll);
    loadProductArray();
    loadWishlistArray();
  }

  @override
  void dispose() {
    if (instance == this) {
      instance = null;
    }

    searchDebounceTimer?.cancel();
    productScrollController.removeListener(handleProductScroll);
    productScrollController.dispose();
    searchController.dispose();
    super.dispose();
  }

  Future<void> refreshLoadedProducts() async {
    if (!mounted) {
      return;
    }

    double previousScrollOffset = 0;

    if (productScrollController.hasClients) {
      previousScrollOffset = productScrollController.offset;
    }

    await loadProductArray();

    if (!mounted) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((Duration timeStamp) {
      if (!mounted || !productScrollController.hasClients) {
        return;
      }

      double maximumScrollOffset =
          productScrollController.position.maxScrollExtent;

      double restoredScrollOffset = previousScrollOffset
          .clamp(0.0, maximumScrollOffset)
          .toDouble();

      productScrollController.jumpTo(restoredScrollOffset);
    });
  }

  Future<void> loadProductArray() async {
    int requestId = productRequestId + 1;
    productRequestId = requestId;

    setState(() {
      isLoading = true;
      isLoadingMore = false;
      hasMoreProducts = false;
      currentPage = 1;
      totalProducts = 0;
      errorMessage = '';
      productArray = <Map<String, dynamic>>[];
    });

    List<Map<String, dynamic>> fetchedAllProductArray =
        <Map<String, dynamic>>[];

    Set<String> existingProductIdSet = <String>{};

    int fetchedTotalProducts = 0;
    int fetchedCurrentPage = 1;
    int requestedPage = 1;
    bool fetchedHasMoreProducts = true;

    try {
      while (fetchedHasMoreProducts) {
        Map<String, dynamic> pageData = await ProductService.getProductPage(
          gender: selectedGender.isEmpty ? null : selectedGender,
          category: selectedCategory.isEmpty ? null : selectedCategory,
          searchKeyword: searchKeyword.isEmpty ? null : searchKeyword,
          priceRange: selectedPriceRange.isEmpty ? null : selectedPriceRange,
          page: requestedPage,
          pageSize: productPageSize,
        );

        if (!mounted || requestId != productRequestId) {
          return;
        }

        List<Map<String, dynamic>> fetchedProductArray =
            pageData['productArray'] as List<Map<String, dynamic>>;

        for (Map<String, dynamic> product in fetchedProductArray) {
          String productId = (product['productId'] ?? '').toString();

          if (!existingProductIdSet.contains(productId)) {
            fetchedAllProductArray.add(product);
            existingProductIdSet.add(productId);
          }
        }

        fetchedTotalProducts = pageData['totalProducts'] as int;
        fetchedCurrentPage = pageData['currentPage'] as int;

        fetchedHasMoreProducts =
            pageData['hasMore'] == true && fetchedProductArray.isNotEmpty;

        requestedPage++;
      }

      if (!mounted || requestId != productRequestId) {
        return;
      }

      SharedPreferences sharedPreferences =
          await SharedPreferences.getInstance();

      String productOrderKey = 'stylemart_product_order';
      List<String>? savedProductIdArray = sharedPreferences.getStringList(
        productOrderKey,
      );

      if (savedProductIdArray == null || savedProductIdArray.isEmpty) {
        fetchedAllProductArray.shuffle();

        savedProductIdArray = fetchedAllProductArray
            .map((product) {
              return (product['productId'] ?? '').toString();
            })
            .where((productId) {
              return productId.isNotEmpty;
            })
            .toList();

        await sharedPreferences.setStringList(
          productOrderKey,
          savedProductIdArray,
        );
      } else {
        Map<String, int> productOrderMap = <String, int>{};

        for (int index = 0; index < savedProductIdArray.length; index++) {
          productOrderMap[savedProductIdArray[index]] = index;
        }

        List<Map<String, dynamic>> newProductArray = <Map<String, dynamic>>[];

        for (Map<String, dynamic> product in fetchedAllProductArray) {
          String productId = (product['productId'] ?? '').toString();

          if (!productOrderMap.containsKey(productId)) {
            newProductArray.add(product);
          }
        }

        for (Map<String, dynamic> product in newProductArray) {
          String productId = (product['productId'] ?? '').toString();

          if (productId.isNotEmpty) {
            savedProductIdArray.add(productId);
            productOrderMap[productId] = productOrderMap.length;
          }
        }

        fetchedAllProductArray.sort((productA, productB) {
          String productIdA = (productA['productId'] ?? '').toString();
          String productIdB = (productB['productId'] ?? '').toString();

          int orderA = productOrderMap[productIdA] ?? 999999;
          int orderB = productOrderMap[productIdB] ?? 999999;

          return orderA.compareTo(orderB);
        });

        await sharedPreferences.setStringList(
          productOrderKey,
          savedProductIdArray,
        );
      }

      if (!mounted || requestId != productRequestId) {
        return;
      }

      setState(() {
        productArray = fetchedAllProductArray;
        totalProducts = fetchedTotalProducts;
        currentPage = fetchedCurrentPage;
        hasMoreProducts = false;
        isLoading = false;
        isLoadingMore = false;
      });
    } catch (error) {
      if (!mounted || requestId != productRequestId) {
        return;
      }

      setState(() {
        isLoading = false;
        isLoadingMore = false;
        errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> loadMoreProducts() async {
    if (isLoading || isLoadingMore || !hasMoreProducts) {
      return;
    }

    int requestId = productRequestId;
    int nextPage = currentPage + 1;

    setState(() {
      isLoadingMore = true;
      errorMessage = '';
    });

    try {
      Map<String, dynamic> pageData = await ProductService.getProductPage(
        gender: selectedGender.isEmpty ? null : selectedGender,
        category: selectedCategory.isEmpty ? null : selectedCategory,
        searchKeyword: searchKeyword.isEmpty ? null : searchKeyword,
        priceRange: selectedPriceRange.isEmpty ? null : selectedPriceRange,
        page: nextPage,
        pageSize: productPageSize,
      );

      if (!mounted || requestId != productRequestId) {
        return;
      }

      List<Map<String, dynamic>> fetchedProductArray =
          pageData['productArray'] as List<Map<String, dynamic>>;

      Set<String> existingProductIdSet = <String>{};

      for (Map<String, dynamic> product in productArray) {
        existingProductIdSet.add((product['productId'] ?? '').toString());
      }

      for (Map<String, dynamic> product in fetchedProductArray) {
        String productId = (product['productId'] ?? '').toString();

        if (!existingProductIdSet.contains(productId)) {
          productArray.add(product);
          existingProductIdSet.add(productId);
        }
      }

      setState(() {
        totalProducts = pageData['totalProducts'] as int;
        currentPage = pageData['currentPage'] as int;
        hasMoreProducts =
            pageData['hasMore'] == true && fetchedProductArray.isNotEmpty;
        isLoadingMore = false;
      });
    } catch (error) {
      if (!mounted || requestId != productRequestId) {
        return;
      }

      setState(() {
        isLoadingMore = false;
        errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void handleProductScroll() {
    if (!productScrollController.hasClients) {
      return;
    }

    if (productScrollController.position.extentAfter < 400) {
      loadMoreProducts();
    }
  }

  void handleSearchChanged(String value) {
    log('SEARCH INPUT: $value');

    setState(() {
      searchKeyword = value;
    });

    productRequestId++;
    searchDebounceTimer?.cancel();

    searchDebounceTimer = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) {
        return;
      }

      loadProductArray();
    });
  }

  Future<void> loadWishlistArray() async {
    await context.read<WishlistProvider>().loadWishlist();
  }

  void selectGender(String gender) {
    searchDebounceTimer?.cancel();

    setState(() {
      selectedGender = gender;
    });

    loadProductArray();
  }

  void selectCategory(String category) {
    searchDebounceTimer?.cancel();

    setState(() {
      selectedCategory = category;
    });

    loadProductArray();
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
        surfaceTintColor: const Color(0xFFF7EAF2),
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(2),
              child: ClipOval(
                child: Image.asset(
                  'assets/images/logo.png',
                  width: 38,
                  height: 38,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return const Icon(
                      Icons.shopping_bag_outlined,
                      color: Color(0xFFB51E70),
                      size: 30,
                    );
                  },
                ),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'StyleMart',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'View Cart',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (BuildContext context) {
                    return const CartScreen();
                  },
                ),
              );
            },
            icon: const Icon(Icons.shopping_cart_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: searchController,
                style: const TextStyle(fontSize: 14),
                onChanged: handleSearchChanged,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  hintText: 'Search products...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: searchKeyword.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            searchController.clear();
                            searchDebounceTimer?.cancel();

                            setState(() {
                              searchKeyword = '';
                            });

                            loadProductArray();
                          },
                          icon: const Icon(Icons.close),
                        ),
                  filled: true,
                  fillColor: const Color(0xFFF7EAF2),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: Color(0xFFB51E70),
                      width: 1.5,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: buildCheckboxFilter(
                      title: 'Price',
                      labels: const [
                        'All',
                        'Under ₹500',
                        '₹500–₹1000',
                        'Above ₹1000',
                      ],
                      values: const ['', 'under_500', '500_1000', 'above_1000'],
                      selectedValue: selectedPriceRange,
                      onChanged: (String value) {
                        searchDebounceTimer?.cancel();

                        setState(() {
                          selectedPriceRange = value;
                        });

                        loadProductArray();
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: buildCheckboxFilter(
                      title: 'Shop for',
                      labels: const ['All', 'Men', 'Women', 'Kids'],
                      values: const ['', 'men', 'women', 'kids'],
                      selectedValue: selectedGender,
                      onChanged: selectGender,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: buildCheckboxFilter(
                      title: 'Categories',
                      labels: const ['All', 'Dresses', 'Slippers'],
                      values: const ['', 'dress', 'slipper'],
                      selectedValue: selectedCategory,
                      onChanged: selectCategory,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Explore products',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF7F164D),
                    ),
                  ),
                  Text(
                    '$totalProducts items',
                    style: const TextStyle(color: Color(0xFF806D77)),
                  ),
                ],
              ),
            ),
            Expanded(child: buildProductContent()),
          ],
        ),
      ),
    );
  }

  Widget buildCheckboxFilter({
    required String title,
    required List<String> labels,
    required List<String> values,
    required String selectedValue,
    required void Function(String value) onChanged,
  }) {
    return PopupMenuButton<String>(
      tooltip: title,
      onSelected: onChanged,
      itemBuilder: (BuildContext context) {
        return List<PopupMenuEntry<String>>.generate(labels.length, (
          int index,
        ) {
          bool isSelected = selectedValue == values[index];

          return PopupMenuItem<String>(
            value: values[index],
            child: Row(
              children: [
                Icon(
                  isSelected ? Icons.check_box : Icons.check_box_outline_blank,
                  color: isSelected ? const Color(0xFFB51E70) : Colors.grey,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    labels[index],
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          );
        });
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: selectedValue.isEmpty
              ? const Color(0xFFF7EAF2)
              : const Color(0xFFF4D5E5),
          border: Border.all(
            color: selectedValue.isEmpty
                ? const Color(0xFFE8D8E0)
                : const Color(0xFFB51E70),
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF51434A),
                ),
              ),
            ),
            const Icon(Icons.keyboard_arrow_down, size: 18),
          ],
        ),
      ),
    );
  }

  Widget buildProductContent() {
    if (isLoading && productArray.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFB51E70)),
      );
    }

    if (errorMessage.isNotEmpty && productArray.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(errorMessage, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: loadProductArray,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (productArray.isEmpty) {
      return const Center(child: Text('No products found.'));
    }

    int extraItemCount = 0;

    if (isLoadingMore || errorMessage.isNotEmpty) {
      extraItemCount = 1;
    }

    return GridView.builder(
      controller: productScrollController,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: productArray.length + extraItemCount,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        mainAxisExtent: 292,
      ),
      itemBuilder: (BuildContext context, int index) {
        if (index >= productArray.length) {
          if (isLoadingMore) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFB51E70)),
            );
          }

          return Center(
            child: TextButton(
              onPressed: loadMoreProducts,
              child: const Text('Retry loading products'),
            ),
          );
        }

        return buildProductCard(productArray[index]);
      },
    );
  }

  Widget buildFilterSection({
    required String title,
    required List<String> labels,
    required List<String> values,
    required String selectedValue,
    required void Function(String value) onSelected,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 14,
                color: Color(0xFF51434A),
              ),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 36,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              itemCount: labels.length,
              separatorBuilder: (context, index) {
                return const SizedBox(width: 8);
              },
              itemBuilder: (context, index) {
                bool isSelected = selectedValue == values[index];

                return ChoiceChip(
                  label: Text(labels[index]),
                  selected: isSelected,
                  onSelected: (bool selected) {
                    if (selected) {
                      onSelected(values[index]);
                    }
                  },
                  selectedColor: const Color(0xFFF4D5E5),
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: isSelected
                        ? const Color(0xFF7F164D)
                        : const Color(0xFF5F5158),
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                  side: BorderSide(
                    color: isSelected
                        ? const Color(0xFFB51E70)
                        : const Color(0xFFE8D8E0),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget buildProductImage(Map<String, dynamic> product) {
    List<dynamic> pictureArray = product['pictureArray'] is List
        ? product['pictureArray'] as List<dynamic>
        : <dynamic>[];

    if (pictureArray.isEmpty) {
      return const Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 60,
          color: Color(0xFFB51E70),
        ),
      );
    }

    String picturePath = pictureArray.first.toString();
    String imageUrl = picturePath;

    if (!picturePath.startsWith('http://') &&
        !picturePath.startsWith('https://')) {
      String normalizedPath = picturePath.startsWith('/')
          ? picturePath
          : '/$picturePath';

      imageUrl = '${ApiConfig.baseUrl}$normalizedPath';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Image.network(
        imageUrl,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.contain,
        loadingBuilder:
            (
              BuildContext context,
              Widget child,
              ImageChunkEvent? loadingProgress,
            ) {
              if (loadingProgress == null) {
                return child;
              }

              return const Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Color(0xFFB51E70),
                ),
              );
            },
        errorBuilder:
            (BuildContext context, Object error, StackTrace? stackTrace) {
              return const Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  size: 60,
                  color: Color(0xFFB51E70),
                ),
              );
            },
      ),
    );
  }

  Widget buildProductImageGallery(
    Map<String, dynamic> product,
    int selectedImageIndex,
    void Function(int index) onImageChanged,
  ) {
    List<dynamic> pictureArray = product['pictureArray'] is List
        ? product['pictureArray'] as List<dynamic>
        : <dynamic>[];

    if (pictureArray.isEmpty) {
      return buildProductImage(product);
    }

    int safeIndex = selectedImageIndex < pictureArray.length
        ? selectedImageIndex
        : 0;

    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            itemCount: pictureArray.length,
            onPageChanged: onImageChanged,
            itemBuilder: (BuildContext context, int index) {
              String picturePath = pictureArray[index].toString();
              String imageUrl = picturePath;

              if (!picturePath.startsWith('http://') &&
                  !picturePath.startsWith('https://')) {
                String normalizedPath = picturePath.startsWith('/')
                    ? picturePath
                    : '/$picturePath';

                imageUrl = '${ApiConfig.baseUrl}$normalizedPath';
              }

              return Container(
                width: double.infinity,
                height: double.infinity,
                color: const Color(0xFFFFF5F9),
                padding: const EdgeInsets.all(8),
                alignment: Alignment.center,
                child: Image.network(
                  imageUrl,
                  width: double.infinity,
                  height: double.infinity,
                  fit: BoxFit.contain,
                  errorBuilder:
                      (
                        BuildContext context,
                        Object error,
                        StackTrace? stackTrace,
                      ) {
                        return const Center(
                          child: Icon(
                            Icons.broken_image_outlined,
                            size: 50,
                            color: Color(0xFFB51E70),
                          ),
                        );
                      },
                ),
              );
            },
          ),
        ),
        if (pictureArray.length > 1)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(pictureArray.length, (int index) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: safeIndex == index ? 18 : 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: safeIndex == index
                        ? const Color(0xFFB51E70)
                        : const Color(0xFFE8B8D0),
                    borderRadius: BorderRadius.circular(8),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget buildProductCard(Map<String, dynamic> product) {
    WishlistProvider wishlistProvider = context.watch<WishlistProvider>();
    String name = (product['name'] ?? 'Product').toString();
    num price = product['price'] is num ? product['price'] as num : 0;

    num ratingAverage = product['ratingAverage'] is num
        ? product['ratingAverage'] as num
        : 0;
    int ratingCount = product['ratingCount'] is num
        ? (product['ratingCount'] as num).toInt()
        : 0;
    num demoRatingAverage = product['demoRatingAverage'] is num
        ? product['demoRatingAverage'] as num
        : 0;
    int demoRatingCount = product['demoRatingCount'] is num
        ? (product['demoRatingCount'] as num).toInt()
        : 0;

    num combinedRatingTotal =
        (ratingAverage * ratingCount) + (demoRatingAverage * demoRatingCount);
    int combinedRatingCount = ratingCount + demoRatingCount;

    num combinedRatingAverage = combinedRatingCount > 0
        ? combinedRatingTotal / combinedRatingCount
        : 0;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        showProductDetails(product);
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFFFAFC),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFEEDCE7)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x087F164D),
              blurRadius: 10,
              offset: Offset(0, 3),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 200,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Transform.translate(
                        offset: const Offset(0, 6),
                        child: buildProductImage(product),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7EAF2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.star,
                            color: Color(0xFFFFB400),
                            size: 13,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            combinedRatingAverage.toStringAsFixed(1),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: SizedBox(
                height: 32,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                    ),
                  ),
                ),
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 0, 4, 0),
              child: Transform.translate(
                offset: const Offset(0, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '₹${price.toStringAsFixed(0)}',
                        style: const TextStyle(
                          color: Color(0xFFB51E70),
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 32,
                      ),
                      icon: Icon(
                        wishlistProvider.wishlistKeySet.any((String key) {
                              return key.startsWith(
                                '${(product['productId'] ?? '').toString()}|',
                              );
                            })
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: const Color(0xFFE91E63),
                        size: 21,
                      ),
                      onPressed: () async {
                        String productId = (product['productId'] ?? '')
                            .toString();

                        if (productId.isEmpty) {
                          return;
                        }

                        List<Map<String, dynamic>> savedItems = wishlistProvider
                            .itemArray
                            .where((Map<String, dynamic> item) {
                              return (item['productId'] ?? '').toString() ==
                                  productId;
                            })
                            .toList();

                        try {
                          if (savedItems.isNotEmpty) {
                            await wishlistProvider.removeProductFromWishlist(
                              productId,
                            );

                            if (!mounted) {
                              return;
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Removed from wishlist'),
                              ),
                            );

                            return;
                          }

                          List<dynamic> stockArray =
                              product['stockArray'] is List
                              ? product['stockArray'] as List<dynamic>
                              : <dynamic>[];

                          String selectedSize = '';

                          for (dynamic stockItem in stockArray) {
                            if (stockItem is Map<String, dynamic>) {
                              dynamic quantity = stockItem['quantity'];

                              if (quantity is num && quantity > 0) {
                                selectedSize = (stockItem['size'] ?? '')
                                    .toString();
                                break;
                              }
                            }
                          }

                          if (selectedSize.isEmpty) {
                            if (!mounted) {
                              return;
                            }

                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'This product is currently out of stock',
                                ),
                              ),
                            );

                            return;
                          }

                          await wishlistProvider.addToWishlist(
                            productId: productId,
                            size: selectedSize,
                          );

                          if (!mounted) {
                            return;
                          }

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Added to wishlist')),
                          );
                        } catch (error) {
                          await loadWishlistArray();

                          if (!mounted) {
                            return;
                          }

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Could not update wishlist. Please try again.',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildReviewSection({
    required List<Map<String, dynamic>> reviewArray,
    required int selectedRating,
    required TextEditingController commentController,
    required bool isSubmitting,
    required String reviewMessage,
    required bool isReviewMessageSuccess,
    required void Function(int rating) onRatingChanged,
    required VoidCallback onSubmit,
  }) {
    List<Map<String, dynamic>> genuineReviewArray = <Map<String, dynamic>>[];

    List<Map<String, dynamic>> demoReviewArray = <Map<String, dynamic>>[];

    for (Map<String, dynamic> review in reviewArray) {
      if (review['isDemo'] == true) {
        demoReviewArray.add(review);
        continue;
      }

      genuineReviewArray.add(review);
    }

    num genuineRatingTotal = 0;

    for (Map<String, dynamic> review in genuineReviewArray) {
      dynamic ratingValue = review['rating'];

      if (ratingValue is num) {
        genuineRatingTotal += ratingValue;
      }
    }
    num demoRatingTotal = 0;

    for (Map<String, dynamic> review in demoReviewArray) {
      dynamic ratingValue = review['rating'];

      if (ratingValue is num) {
        demoRatingTotal += ratingValue;
      }
    }

    num combinedRatingTotal = genuineRatingTotal + demoRatingTotal;
    int combinedRatingCount =
        genuineReviewArray.length + demoReviewArray.length;

    num combinedRatingAverage = combinedRatingCount > 0
        ? combinedRatingTotal / combinedRatingCount
        : 0;

    Widget buildReviewCard(Map<String, dynamic> review, bool isDemo) {
      String userName = (review['userName'] ?? 'Customer').toString();
      String comment = (review['comment'] ?? '').toString();

      int rating = review['rating'] is num
          ? (review['rating'] as num).toInt()
          : 0;

      String createdAtText = '';

      dynamic createdAtValue = review['createdAt'];

      if (createdAtValue != null) {
        DateTime? createdAt = DateTime.tryParse(createdAtValue.toString());

        if (createdAt != null) {
          createdAtText =
              '${createdAt.day.toString().padLeft(2, '0')}/'
              '${createdAt.month.toString().padLeft(2, '0')}/'
              '${createdAt.year}';
        }
      }

      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: const Color(0xFFF0E4EA)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: const Color(0xFFF4D5E5),
                  child: Text(
                    userName.isEmpty ? 'C' : userName[0].toUpperCase(),
                    style: const TextStyle(
                      color: Color(0xFF7F164D),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      if (isDemo)
                        const Text(
                          'DEMO REVIEW',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF9A647D),
                          ),
                        ),
                    ],
                  ),
                ),
                if (createdAtText.isNotEmpty)
                  Text(
                    createdAtText,
                    style: const TextStyle(
                      fontSize: 10,
                      color: Color(0xFF806D77),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              children: List<Widget>.generate(5, (int starIndex) {
                return Icon(
                  starIndex < rating ? Icons.star : Icons.star_border,
                  color: const Color(0xFFFFB400),
                  size: 17,
                );
              }),
            ),
            if (comment.isNotEmpty) ...[
              const SizedBox(height: 7),
              Text(
                comment,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Color(0xFF5F5158),
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 32, color: Color(0xFFE8D8E0)),
        Row(
          children: [
            const Icon(Icons.star, color: Color(0xFFFFB400), size: 25),
            const SizedBox(width: 5),
            Text(
              combinedRatingAverage.toStringAsFixed(1),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (demoReviewArray.isNotEmpty) ...[
          const SizedBox(height: 5),
          const Text(
            'Rating includes demo reviews.',
            style: TextStyle(fontSize: 11, color: Color(0xFF806D77)),
          ),
        ],
        const SizedBox(height: 16),
        const Text(
          'Reviews',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFF7F164D),
          ),
        ),
        const SizedBox(height: 10),
        if (reviewArray.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE8D8E0)),
            ),
            child: const Text(
              'No reviews yet. Be the first to share your experience with this product.',
              style: TextStyle(color: Color(0xFF806D77), height: 1.4),
            ),
          ),
        if (reviewArray.isNotEmpty)
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: reviewArray.length,
            separatorBuilder: (BuildContext context, int index) {
              return const Divider(height: 20, color: Color(0xFFE8D8E0));
            },
            itemBuilder: (BuildContext context, int index) {
              return buildReviewCard(
                reviewArray[index],
                reviewArray[index]['isDemo'] == true,
              );
            },
          ),
        const SizedBox(height: 20),
        const Text(
          'Write a Review',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF7F164D),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Share your rating and experience with this product.',
          style: TextStyle(fontSize: 12, color: Color(0xFF806D77)),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Text(
              'Your rating:',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(width: 8),
            ...List<Widget>.generate(5, (int index) {
              int ratingValue = index + 1;

              return IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: isSubmitting
                    ? null
                    : () {
                        onRatingChanged(ratingValue);
                      },
                icon: Icon(
                  ratingValue <= selectedRating
                      ? Icons.star
                      : Icons.star_border,
                  color: const Color(0xFFFFB400),
                  size: 25,
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          controller: commentController,
          enabled: !isSubmitting,
          maxLines: 3,
          maxLength: 500,
          decoration: InputDecoration(
            hintText: 'Write your experience with this product...',
            alignLabelWithHint: true,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE8D8E0)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Color(0xFFE8D8E0)),
            ),
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: isSubmitting ? null : onSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB51E70),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            child: isSubmitting
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Submit Review'),
          ),
        ),
        if (reviewMessage.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isReviewMessageSuccess
                  ? const Color(0xFFE8F5E9)
                  : const Color(0xFFFFEBEE),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isReviewMessageSuccess ? Colors.green : Colors.red,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isReviewMessageSuccess
                      ? Icons.check_circle
                      : Icons.error_outline,
                  color: isReviewMessageSuccess ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    reviewMessage,
                    style: TextStyle(
                      color: isReviewMessageSuccess
                          ? Colors.green.shade800
                          : Colors.red.shade800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  void showProductDetails(Map<String, dynamic> product) {
    String name = (product['name'] ?? 'Product').toString();
    String description = (product['description'] ?? '').toString();
    num price = product['price'] is num ? product['price'] as num : 0;
    String productId = (product['productId'] ?? '').toString();

    Future<List<Map<String, dynamic>>> reviewFuture =
        ReviewService.getReviewArray(productId: productId);

    bool isSubmittingReview = false;
    String reviewMessage = '';
    bool isReviewMessageSuccess = false;
    int selectedRating = 5;
    TextEditingController reviewCommentController = TextEditingController();

    List<dynamic> stockArray = product['stockArray'] is List
        ? product['stockArray'] as List<dynamic>
        : <dynamic>[];

    List<Map<String, dynamic>> availableStockArray = <Map<String, dynamic>>[];

    for (dynamic stockItem in stockArray) {
      if (stockItem is Map<String, dynamic>) {
        dynamic quantityValue = stockItem['quantity'];
        int quantity = quantityValue is num ? quantityValue.toInt() : 0;

        availableStockArray.add(<String, dynamic>{
          'size': (stockItem['size'] ?? '').toString(),
          'quantity': quantity,
        });
      }
    }

    String selectedSize = '';
    int selectedQuantity = 1;
    bool isAddingToCart = false;
    int selectedImageIndex = 0;

    for (Map<String, dynamic> stockItem in availableStockArray) {
      if ((stockItem['quantity'] as int) > 0) {
        selectedSize = stockItem['size'] as String;
        break;
      }
    }

    Navigator.of(context)
        .push(
          MaterialPageRoute<void>(
            builder: (BuildContext sheetContext) {
              return StatefulBuilder(
                builder: (BuildContext sheetContext, StateSetter setModalState) {
                  int selectedStock = 0;

                  for (Map<String, dynamic> stockItem in availableStockArray) {
                    if (stockItem['size'] == selectedSize) {
                      selectedStock = stockItem['quantity'] as int;
                      break;
                    }
                  }

                  bool hasStock = selectedStock > 0;

                  return Scaffold(
                    backgroundColor: const Color(0xFFFFFAFC),
                    body: SafeArea(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                        child: Column(
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                physics: const ClampingScrollPhysics(),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: IconButton(
                                        tooltip: 'Back',
                                        onPressed: isAddingToCart
                                            ? null
                                            : () {
                                                Navigator.of(sheetContext)
                                                    .pop();
                                              },
                                        icon: const Icon(
                                          Icons.arrow_back,
                                          size: 28,
                                          color: Color(0xFF7F164D),
                                        ),
                                        style: IconButton.styleFrom(
                                          backgroundColor: Colors.transparent,
                                          foregroundColor: const Color(
                                            0xFF7F164D,
                                          ),
                                          minimumSize: const Size(48, 48),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      height: 300,
                                      width: double.infinity,
                                      child: buildProductImageGallery(
                                        product,
                                        selectedImageIndex,
                                        (int index) {
                                          setModalState(() {
                                            selectedImageIndex = index;
                                          });
                                        },
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF7F164D),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      '₹${price.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                        color: Color(0xFF7F164D),
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (description.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      Text(
                                        description,
                                        style: const TextStyle(
                                          height: 1.5,
                                          color: Color(0xFF5F5158),
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: 20),
                                    const Text(
                                      'Choose size',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    if (availableStockArray.isEmpty)
                                      const Text(
                                        'No sizes are available for this product.',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    if (availableStockArray.isNotEmpty)
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: availableStockArray.map((
                                          Map<String, dynamic> stockItem,
                                        ) {
                                          String size =
                                              stockItem['size'] as String;
                                          int quantity =
                                              stockItem['quantity'] as int;
                                          bool inStock = quantity > 0;
                                          bool isSelected =
                                              selectedSize == size;

                                          return ChoiceChip(
                                            label: Text(
                                              inStock
                                                  ? '$size ($quantity)'
                                                  : '$size (Out of stock)',
                                            ),
                                            selected: isSelected,
                                            onSelected: inStock
                                                ? (bool selected) {
                                                    if (!selected) {
                                                      return;
                                                    }

                                                    setModalState(() {
                                                      selectedSize = size;
                                                      selectedQuantity = 1;
                                                    });
                                                  }
                                                : null,
                                            selectedColor: const Color(
                                              0xFFF4D5E5,
                                            ),
                                            backgroundColor: Colors.white,
                                            disabledColor: const Color(
                                              0xFFECE6E9,
                                            ),
                                            labelStyle: TextStyle(
                                              color: !inStock
                                                  ? Colors.grey
                                                  : isSelected
                                                  ? const Color(0xFF7F164D)
                                                  : const Color(0xFF5F5158),
                                              fontWeight: isSelected
                                                  ? FontWeight.bold
                                                  : FontWeight.normal,
                                            ),
                                            side: BorderSide(
                                              color: isSelected
                                                  ? const Color(0xFFB51E70)
                                                  : const Color(0xFFE8D8E0),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    const SizedBox(height: 20),
                                    const Text(
                                      'Quantity',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        IconButton(
                                          tooltip: 'Decrease quantity',
                                          onPressed:
                                              hasStock &&
                                                  selectedQuantity > 1 &&
                                                  !isAddingToCart
                                              ? () {
                                                  setModalState(() {
                                                    selectedQuantity--;
                                                  });
                                                }
                                              : null,
                                          icon: const Icon(
                                            Icons.remove_circle_outline,
                                          ),
                                          color: const Color(0xFFB51E70),
                                        ),
                                        Text(
                                          '$selectedQuantity',
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: 'Increase quantity',
                                          onPressed:
                                              hasStock &&
                                                  selectedQuantity <
                                                      selectedStock &&
                                                  !isAddingToCart
                                              ? () {
                                                  setModalState(() {
                                                    selectedQuantity++;
                                                  });
                                                }
                                              : null,
                                          icon: const Icon(
                                            Icons.add_circle_outline,
                                          ),
                                          color: const Color(0xFFB51E70),
                                        ),
                                        const Spacer(),
                                        if (hasStock)
                                          Text(
                                            '$selectedStock available',
                                            style: const TextStyle(
                                              color: Color(0xFF806D77),
                                              fontSize: 12,
                                            ),
                                          ),
                                      ],
                                    ),

                                    // Customer reviews and review form.
                                    const SizedBox(height: 8),
                                    FutureBuilder<List<Map<String, dynamic>>>(
                                      future: reviewFuture,
                                      builder:
                                          (
                                            BuildContext context,
                                            AsyncSnapshot<
                                              List<Map<String, dynamic>>
                                            >
                                            snapshot,
                                          ) {
                                            if (snapshot.connectionState ==
                                                ConnectionState.waiting) {
                                              return const Padding(
                                                padding: EdgeInsets.all(24),
                                                child: Center(
                                                  child:
                                                      CircularProgressIndicator(
                                                        color: Color(
                                                          0xFFB51E70,
                                                        ),
                                                      ),
                                                ),
                                              );
                                            }

                                            if (snapshot.hasError) {
                                              return Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  const Divider(
                                                    height: 32,
                                                    color: Color(0xFFE8D8E0),
                                                  ),
                                                  const Text(
                                                    'Customer Reviews',
                                                    style: TextStyle(
                                                      fontSize: 18,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color: Color(0xFF7F164D),
                                                    ),
                                                  ),
                                                  const SizedBox(height: 8),
                                                  const Text(
                                                    'Could not load reviews.',
                                                    style: TextStyle(
                                                      color: Colors.red,
                                                    ),
                                                  ),
                                                  TextButton(
                                                    onPressed: () {
                                                      setModalState(() {
                                                        reviewFuture =
                                                            ReviewService.getReviewArray(
                                                              productId:
                                                                  productId,
                                                            );
                                                      });
                                                    },
                                                    child: const Text('Retry'),
                                                  ),
                                                ],
                                              );
                                            }

                                            List<Map<String, dynamic>>
                                            reviewArray =
                                                snapshot.data ??
                                                <Map<String, dynamic>>[];

                                            return buildReviewSection(
                                              reviewArray: reviewArray,
                                              selectedRating: selectedRating,
                                              commentController:
                                                  reviewCommentController,
                                              isSubmitting: isSubmittingReview,
                                              reviewMessage: reviewMessage,
                                              isReviewMessageSuccess:
                                                  isReviewMessageSuccess,
                                              onRatingChanged: (int rating) {
                                                setModalState(() {
                                                  selectedRating = rating;
                                                });
                                              },
                                              onSubmit: () async {
                                                String comment =
                                                    reviewCommentController.text
                                                        .trim();

                                                if (comment.isEmpty) {
                                                  setModalState(() {
                                                    reviewMessage = 'Please enter your review comment.';
                                                    isReviewMessageSuccess =
                                                        false;
                                                  });

                                                  return;
                                                }

                                                String token =
                                                    (await UserSession.getToken() ??
                                                            '')
                                                        .trim();

                                                if (token.isEmpty) {
                                                  if (!sheetContext.mounted) {
                                                    return;
                                                  }

                                                  setModalState(() {
                                                    reviewMessage = 'Please log in to submit a review.';
                                                    isReviewMessageSuccess =
                                                        false;
                                                  });

                                                  return;
                                                }

                                                setModalState(() {
                                                  isSubmittingReview = true;
                                                  reviewMessage = '';
                                                });

                                                try {
                                                  await ReviewService.createReview(
                                                    productId: productId,
                                                    rating: selectedRating,
                                                    comment: comment,
                                                  );

                                                  if (!sheetContext.mounted) {
                                                    return;
                                                  }

                                                  reviewCommentController
                                                      .clear();

                                                  setModalState(() {
                                                    selectedRating = 5;
                                                    isSubmittingReview = false;
                                                    reviewFuture =
                                                        ReviewService.getReviewArray(
                                                          productId: productId,
                                                        );
                                                  });

                                                  await loadProductArray();

                                                  if (!sheetContext.mounted) {
                                                    return;
                                                  }

                                                  setModalState(() {
                                                    reviewMessage = 'Your review was submitted successfully.';
                                                    isReviewMessageSuccess =
                                                        true;
                                                  });
                                                } catch (error) {
                                                  if (!sheetContext.mounted) {
                                                    return;
                                                  }

                                                  setModalState(() {
                                                    isSubmittingReview = false;
                                                    reviewMessage = error
                                                        .toString()
                                                        .replaceFirst(
                                                          'Exception: ',
                                                          '',
                                                        );
                                                    isReviewMessageSuccess =
                                                        false;
                                                  });
                                                }
                                              },
                                            );
                                          },
                                    ),
                                    const SizedBox(height: 20),
                                  ],
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.only(
                                top: 10,
                                bottom: 4,
                              ),
                              decoration: const BoxDecoration(
                                color: Color(0xFFFFFAFC),
                                border: Border(
                                  top: BorderSide(color: Color(0xFFE8D8E0)),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: ElevatedButton.icon(
                                      onPressed:
                                          !hasStock ||
                                              productId.isEmpty ||
                                              isAddingToCart
                                          ? null
                                          : () async {
                                              setModalState(() {
                                                isAddingToCart = true;
                                              });

                                              try {
                                                await context
                                                    .read<CartProvider>()
                                                    .addToCart(
                                                      productId: productId,
                                                      size: selectedSize,
                                                      quantity:
                                                          selectedQuantity,
                                                    );

                                                if (!sheetContext.mounted) {
                                                  return;
                                                }

                                                Navigator.of(sheetContext)
                                                    .pop();

                                                if (!mounted) {
                                                  return;
                                                }

                                                ScaffoldMessenger.of(context)
                                                  ..hideCurrentSnackBar()
                                                  ..showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        '$name added to your cart',
                                                      ),
                                                      backgroundColor:
                                                          Colors.green,
                                                      behavior: SnackBarBehavior
                                                          .floating,
                                                    ),
                                                  );
                                              } catch (error) {
                                                if (!sheetContext.mounted) {
                                                  return;
                                                }

                                                setModalState(() {
                                                  isAddingToCart = false;
                                                });

                                                ScaffoldMessenger.of(context)
                                                  ..hideCurrentSnackBar()
                                                  ..showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        error
                                                            .toString()
                                                            .replaceFirst(
                                                              'Exception: ',
                                                              '',
                                                            ),
                                                      ),
                                                      backgroundColor:
                                                          Colors.red,
                                                      behavior: SnackBarBehavior
                                                          .floating,
                                                    ),
                                                  );
                                              }
                                            },
                                      icon: isAddingToCart
                                          ? const SizedBox(
                                              width: 18,
                                              height: 18,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.shopping_cart_outlined,
                                            ),
                                      label: Text(
                                        isAddingToCart
                                            ? 'Adding to Cart...'
                                            : hasStock
                                            ? 'Add to Cart'
                                            : 'Out of Stock',
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFFB51E70,
                                        ),
                                        foregroundColor: Colors.white,
                                        disabledBackgroundColor:
                                            Colors.grey.shade400,
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed:
                                          !hasStock ||
                                              productId.isEmpty ||
                                              isAddingToCart
                                          ? null
                                          : () {
                                              Map<String, dynamic>
                                              checkoutItem = <String, dynamic>{
                                                'productId': productId,
                                                'productName': name,
                                                'price': price,
                                                'size': selectedSize,
                                                'quantity': selectedQuantity,
                                                'pictureArray':
                                                    product['pictureArray'],
                                              };

                                              Navigator.of(sheetContext).pop();

                                              Navigator.of(context).push(
                                                MaterialPageRoute<void>(
                                                  builder:
                                                      (BuildContext context) {
                                                        return CheckoutScreen(
                                                          itemArray:
                                                              <
                                                                Map<
                                                                  String,
                                                                  dynamic
                                                                >
                                                              >[checkoutItem],
                                                          isCartCheckout: false,
                                                        );
                                                      },
                                                ),
                                              );
                                            },
                                      icon: const Icon(Icons.flash_on),
                                      label: const Text('Buy Now'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: const Color(
                                          0xFFB51E70,
                                        ),
                                        side: const BorderSide(
                                          color: Color(0xFFB51E70),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        )
        .whenComplete(() {
          reviewCommentController.dispose();
        });
  }
}

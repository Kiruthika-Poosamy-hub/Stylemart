// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each

import 'package:flutter/material.dart';

import '../services/product_service.dart';
import '../services/admin_product_service.dart';

class AdminStockScreen extends StatefulWidget {
  const AdminStockScreen({super.key});

  static Future<void> refreshProducts() async {
    await AdminStockScreenState.refreshProducts();
  }

  @override
  State<AdminStockScreen> createState() {
    return AdminStockScreenState();
  }
}

class AdminStockScreenState extends State<AdminStockScreen> {
  static const Color primaryColor = Color(0xFF7F164D);
  static const Color backgroundColor = Color(0xFFFFFAFC);

  static AdminStockScreenState? instance;

  List<Map<String, dynamic>> productArray = <Map<String, dynamic>>[];
  Map<String, List<Map<String, dynamic>>> stockMap =
      <String, List<Map<String, dynamic>>>{};

  bool isLoading = true;
  String errorMessage = '';
  String savingProductId = '';
  bool pendingStockRefresh = false;

  @override
  void initState() {
    super.initState();
    instance = this;
    loadProductArray();
  }

  @override
  void dispose() {
    if (instance == this) {
      instance = null;
    }

    super.dispose();
  }

  static Future<void> refreshProducts() async {
    if (instance != null) {
      await instance!.refreshProductArray();
    }
  }

  Future<void> refreshProductArray() async {
    if (!mounted) {
      return;
    }

    if (savingProductId.isNotEmpty) {
      pendingStockRefresh = true;
      return;
    }

    await loadProductArray();
  }

  Future<void> loadPendingStockRefresh() async {
    if (!mounted || !pendingStockRefresh || savingProductId.isNotEmpty) {
      return;
    }

    pendingStockRefresh = false;
    await loadProductArray();
  }

  Future<void> loadProductArray() async {
    if (!mounted) {
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = '';
    });

    try {
      List<Map<String, dynamic>> fetchedProductArray =
          await ProductService.getProductArray();

      Map<String, List<Map<String, dynamic>>> fetchedStockMap =
          <String, List<Map<String, dynamic>>>{};

      for (Map<String, dynamic> product in fetchedProductArray) {
        String productId = (product['productId'] ?? '').toString();

        List<Map<String, dynamic>> stockArray = <Map<String, dynamic>>[];

        dynamic existingStock = product['stockArray'];

        if (existingStock is List) {
          for (dynamic stockItem in existingStock) {
            if (stockItem is Map) {
              stockArray.add(<String, dynamic>{
                'size': (stockItem['size'] ?? '').toString(),
                'quantity': (stockItem['quantity'] ?? 0).toString(),
              });
            }
          }
        }

        fetchedStockMap[productId] = stockArray;
      }

      if (!mounted) {
        return;
      }

      setState(() {
        productArray = fetchedProductArray;
        stockMap
          ..clear()
          ..addAll(fetchedStockMap);
        isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage = error.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  int getTotalStock(List<Map<String, dynamic>> stockArray) {
    int totalStock = 0;

    for (Map<String, dynamic> stockItem in stockArray) {
      int? quantity = int.tryParse((stockItem['quantity'] ?? '0').toString());

      if (quantity != null && quantity > 0) {
        totalStock += quantity;
      }
    }

    return totalStock;
  }

  int getOutOfStockCount(List<Map<String, dynamic>> stockArray) {
    int count = 0;

    for (Map<String, dynamic> stockItem in stockArray) {
      int? quantity = int.tryParse((stockItem['quantity'] ?? '0').toString());

      if (quantity == 0) {
        count++;
      }
    }

    return count;
  }

  int getLowStockCount(List<Map<String, dynamic>> stockArray) {
    int count = 0;

    for (Map<String, dynamic> stockItem in stockArray) {
      int? quantity = int.tryParse((stockItem['quantity'] ?? '0').toString());

      if (quantity != null && quantity > 0 && quantity <= 5) {
        count++;
      }
    }

    return count;
  }

  Future<void> saveStock(String productId) async {
    List<Map<String, dynamic>> currentStockArray =
        stockMap[productId] ?? <Map<String, dynamic>>[];

    List<Map<String, dynamic>> cleanedStockArray = <Map<String, dynamic>>[];

    for (Map<String, dynamic> stockItem in currentStockArray) {
      String size = (stockItem['size'] ?? '').toString().trim();
      int? quantity = int.tryParse(
        (stockItem['quantity'] ?? '').toString().trim(),
      );

      if (size.isEmpty || quantity == null || quantity < 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Enter a valid size and non-negative quantity.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      cleanedStockArray.add(<String, dynamic>{
        'size': size,
        'quantity': quantity,
      });
    }

    if (cleanedStockArray.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('At least one size is required.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Map<String, dynamic>? currentProduct;

    for (Map<String, dynamic> product in productArray) {
      if ((product['productId'] ?? '').toString() == productId) {
        currentProduct = product;
        break;
      }
    }

    if (currentProduct == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product not found. Refresh the stock list.'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    int stockVersion =
        int.tryParse((currentProduct['stockVersion'] ?? 0).toString()) ?? 0;

    setState(() {
      savingProductId = productId;
    });

    try {
      Map<String, dynamic> updatedProduct =
          await AdminProductService.updateProduct(
            productId: productId,
            updateData: <String, dynamic>{'stockArray': cleanedStockArray},
            expectedStockVersion: stockVersion,
          );

      if (!mounted) {
        return;
      }

      List<Map<String, dynamic>> updatedStockArray = <Map<String, dynamic>>[];

      dynamic serverStockArray = updatedProduct['stockArray'];

      if (serverStockArray is List) {
        for (dynamic stockItem in serverStockArray) {
          if (stockItem is Map) {
            updatedStockArray.add(<String, dynamic>{
              'size': (stockItem['size'] ?? '').toString(),
              'quantity': stockItem['quantity'] ?? 0,
            });
          }
        }
      }

      setState(() {
        stockMap[productId] = updatedStockArray.map((
          Map<String, dynamic> stockItem,
        ) {
          return <String, dynamic>{
            'size': stockItem['size'].toString(),
            'quantity': stockItem['quantity'].toString(),
          };
        }).toList();

        for (Map<String, dynamic> product in productArray) {
          if ((product['productId'] ?? '').toString() == productId) {
            product['stockArray'] = updatedStockArray;
            product['stockVersion'] =
                updatedProduct['stockVersion'] ?? stockVersion + 1;
            break;
          }
        }

        savingProductId = '';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stock updated successfully.'),
          backgroundColor: Colors.green,
        ),
      );

      await loadPendingStockRefresh();
    } catch (error) {
      if (!mounted) {
        return;
      }

      String message = error.toString().replaceFirst('Exception: ', '');
      bool isStockConflict = message.contains(
        'Stock changed because another operation updated it',
      );

      setState(() {
        savingProductId = '';
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isStockConflict
                ? 'Stock changed elsewhere. Refresh the stock list before editing again.'
                : message,
          ),
          backgroundColor: Colors.red,
        ),
      );

      if (isStockConflict) {
        pendingStockRefresh = false;
        await loadProductArray();
      } else {
        await loadPendingStockRefresh();
      }
    }
  }

  Widget buildStockStatus(List<Map<String, dynamic>> stockArray) {
    int totalStock = getTotalStock(stockArray);
    int outOfStockCount = getOutOfStockCount(stockArray);
    int lowStockCount = getLowStockCount(stockArray);

    if (totalStock == 0) {
      return buildStatusLabel(label: 'Out of stock', color: Colors.red);
    }

    if (outOfStockCount > 0 || lowStockCount > 0) {
      return buildStatusLabel(
        label: 'Stock needs attention',
        color: Colors.orange.shade800,
      );
    }

    return buildStatusLabel(
      label: 'Stock available',
      color: Colors.green.shade700,
    );
  }

  Widget buildStatusLabel({required String label, required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget buildSummaryCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Expanded(
      child: Card(
        color: backgroundColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xFFE8D8E0)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          child: Column(
            children: [
              Icon(icon, color: primaryColor, size: 24),
              const SizedBox(height: 7),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: primaryColor,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: Color(0xFF806D77)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildProductCard(Map<String, dynamic> product) {
    String productId = (product['productId'] ?? '').toString();
    String name = (product['name'] ?? 'Product').toString();
    String category = (product['category'] ?? '').toString();
    String gender = (product['gender'] ?? '').toString();

    List<Map<String, dynamic>> currentStockArray =
        stockMap[productId] ?? <Map<String, dynamic>>[];

    int totalStock = getTotalStock(currentStockArray);
    bool isSaving = savingProductId == productId;
    bool isAnySaving = savingProductId.isNotEmpty;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: backgroundColor,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE8D8E0)),
      ),
      child: ExpansionTile(
        key: ValueKey<String>('stock_$productId'),
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        leading: Container(
          width: 43,
          height: 43,
          decoration: BoxDecoration(
            color: const Color(0xFFF7EAF2),
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.inventory_2_outlined, color: primaryColor),
        ),
        title: Text(
          name,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: primaryColor,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '${category == 'dress' ? 'Dress' : 'Slippers'}'
            ' • ${gender.isEmpty ? 'Unknown' : gender}'
            ' • Total: $totalStock',
            style: const TextStyle(fontSize: 12),
          ),
        ),
        trailing: const Icon(Icons.expand_more),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Size-wise stock',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              buildStockStatus(currentStockArray),
            ],
          ),
          const SizedBox(height: 12),
          if (currentStockArray.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('No size entries available for this product.'),
            ),
          for (int index = 0; index < currentStockArray.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      key: ValueKey<String>('stock_size_${productId}_$index'),
                      initialValue: currentStockArray[index]['size'].toString(),
                      enabled: !isAnySaving,
                      decoration: InputDecoration(
                        labelText: 'Size',
                        filled: true,
                        fillColor: const Color(0xFFF7EAF2),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFE8D8E0),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: primaryColor,
                            width: 1.5,
                          ),
                        ),
                        isDense: true,
                      ),
                      onChanged: (String value) {
                        currentStockArray[index]['size'] = value;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextFormField(
                      key: ValueKey<String>(
                        'stock_quantity_${productId}_$index',
                      ),
                      initialValue: currentStockArray[index]['quantity']
                          .toString(),
                      enabled: !isAnySaving,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Quantity',
                        filled: true,
                        fillColor: const Color(0xFFF7EAF2),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFE8D8E0),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: primaryColor,
                            width: 1.5,
                          ),
                        ),
                        isDense: true,
                      ),
                      onChanged: (String value) {
                        currentStockArray[index]['quantity'] = value;
                      },
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove size',
                    onPressed: isAnySaving
                        ? null
                        : () {
                            setState(() {
                              currentStockArray.removeAt(index);
                            });
                          },
                    icon: const Icon(
                      Icons.remove_circle_outline,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: isAnySaving
                  ? null
                  : () {
                      setState(() {
                        currentStockArray.add(<String, dynamic>{
                          'size': '',
                          'quantity': '0',
                        });
                      });
                    },
              icon: const Icon(Icons.add),
              label: const Text('Add size'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isAnySaving
                  ? null
                  : () {
                      saveStock(productId);
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: isSaving
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(isSaving ? 'Saving...' : 'Save Stock'),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildContent() {
    if (isLoading && productArray.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: primaryColor),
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
              FilledButton(
                onPressed: loadProductArray,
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

    if (productArray.isEmpty) {
      return const Center(child: Text('No products available.'));
    }

    int totalStock = 0;
    int lowStockSizeCount = 0;
    int outOfStockSizeCount = 0;

    for (Map<String, dynamic> product in productArray) {
      String productId = (product['productId'] ?? '').toString();
      List<Map<String, dynamic>> currentStockArray =
          stockMap[productId] ?? <Map<String, dynamic>>[];

      totalStock += getTotalStock(currentStockArray);
      lowStockSizeCount += getLowStockCount(currentStockArray);
      outOfStockSizeCount += getOutOfStockCount(currentStockArray);
    }

    return RefreshIndicator(
      onRefresh: loadProductArray,
      color: primaryColor,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: [
          Row(
            children: [
              buildSummaryCard(
                title: 'Products',
                value: productArray.length.toString(),
                icon: Icons.shopping_bag_outlined,
              ),
              buildSummaryCard(
                title: 'Total units',
                value: totalStock.toString(),
                icon: Icons.inventory_2_outlined,
              ),
            ],
          ),
          Row(
            children: [
              buildSummaryCard(
                title: 'Low-stock sizes',
                value: lowStockSizeCount.toString(),
                icon: Icons.warning_amber_outlined,
              ),
              buildSummaryCard(
                title: 'Out-of-stock sizes',
                value: outOfStockSizeCount.toString(),
                icon: Icons.remove_shopping_cart_outlined,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Products and available sizes',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: 10),
          for (Map<String, dynamic> product in productArray)
            buildProductCard(product),
        ],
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
          'Manage Stock',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh stock',
            onPressed: isLoading ? null : loadProductArray,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(child: buildContent()),
    );
  }
}

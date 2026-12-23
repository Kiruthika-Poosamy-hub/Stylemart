// ignore_for_file: prefer_final_locals, prefer_final_fields, prefer_final_in_for_each

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config/api_config.dart';
import '../services/product_service.dart';
import '../services/admin_product_service.dart';
import '../services/upload_service.dart';

class AdminProductScreen extends StatefulWidget {
  const AdminProductScreen({super.key});

  @override
  State<AdminProductScreen> createState() {
    return AdminProductScreenState();
  }
}

class AdminProductScreenState extends State<AdminProductScreen> {
  static AdminProductScreenState? instance;

  ImagePicker imagePicker = ImagePicker();

  List<Map<String, dynamic>> productArray = <Map<String, dynamic>>[];
  bool isLoading = true;
  String errorMessage = '';

  bool isProductFormOpen = false;
  bool isDeletingProduct = false;
  bool pendingProductRefresh = false;
  bool hasOrderChanges = false;
  bool isSavingOrder = false;
  List<String> originalProductIdArray = <String>[];
  static const Color primaryColor = Color(0xFF7F164D);
  static const Color backgroundColor = Color(0xFFFFFAFC);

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

  static void refreshProducts() {
    if (instance != null) {
      instance!.refreshLoadedProducts();
    }
  }

  void refreshLoadedProducts() {
    if (!mounted) {
      return;
    }

    if (isProductFormOpen ||
        isDeletingProduct ||
        isSavingOrder ||
        hasOrderChanges) {
      pendingProductRefresh = true;
      return;
    }

    loadProductArray();
  }

  Future<void> loadPendingProductRefresh() async {
    if (!pendingProductRefresh) {
      return;
    }

    pendingProductRefresh = false;

    if (mounted && !isProductFormOpen && !isDeletingProduct) {
      await loadProductArray();
    }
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

      if (!mounted) {
        return;
      }

      setState(() {
        productArray = fetchedProductArray;
        originalProductIdArray = getProductIdArray();
        hasOrderChanges = false;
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

  List<String> getProductIdArray() {
    List<String> productIdArray = <String>[];

    for (Map<String, dynamic> product in productArray) {
      productIdArray.add((product['productId'] ?? '').toString());
    }

    return productIdArray;
  }

  void reorderProduct(int oldIndex, int newIndex) {
    if (isSavingOrder || isLoading || oldIndex == newIndex) {
      return;
    }
    setState(() {
      Map<String, dynamic> movedProduct = productArray.removeAt(oldIndex);
      productArray.insert(newIndex, movedProduct);

      List<String> currentProductIdArray = getProductIdArray();
      hasOrderChanges = false;

      for (int index = 0; index < currentProductIdArray.length; index++) {
        if (currentProductIdArray[index] != originalProductIdArray[index]) {
          hasOrderChanges = true;
          break;
        }
      }
    });
  }

  Future<void> saveProductOrder() async {
    if (!hasOrderChanges || isSavingOrder) {
      return;
    }

    setState(() {
      isSavingOrder = true;
    });

    try {
      await AdminProductService.reorderProductArray(
        productIdArray: getProductIdArray(),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        originalProductIdArray = getProductIdArray();
        hasOrderChanges = false;
        isSavingOrder = false;
        pendingProductRefresh = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product order saved successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isSavingOrder = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  int getTotalStock(Map<String, dynamic> product) {
    dynamic stockData = product['stockArray'];

    if (stockData is! List) {
      return 0;
    }

    int totalStock = 0;

    for (dynamic stockItem in stockData) {
      if (stockItem is Map<String, dynamic> && stockItem['quantity'] is num) {
        totalStock += (stockItem['quantity'] as num).toInt();
      }
    }

    return totalStock;
  }

  String getImageUrl(String picturePath) {
    if (picturePath.startsWith('http://') ||
        picturePath.startsWith('https://')) {
      return picturePath;
    }

    String normalizedPath = picturePath.startsWith('/')
        ? picturePath
        : '/$picturePath';

    return '${ApiConfig.baseUrl}$normalizedPath';
  }

  Widget buildProductImage(Map<String, dynamic> product) {
    dynamic pictureData = product['pictureArray'];

    if (pictureData is! List || pictureData.isEmpty) {
      return const Icon(
        Icons.shopping_bag_outlined,
        size: 42,
        color: primaryColor,
      );
    }

    return Image.network(
      getImageUrl(pictureData.first.toString()),
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) {
        return const Icon(
          Icons.broken_image_outlined,
          size: 42,
          color: primaryColor,
        );
      },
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
          'Manage Products',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          if (hasOrderChanges || isSavingOrder)
            IconButton(
              onPressed: isSavingOrder ? null : saveProductOrder,
              tooltip: 'Save Order',
              icon: isSavingOrder
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.save_outlined,
                      color: Colors.white,
                      size: 30,
                    ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: hasOrderChanges || isSavingOrder
            ? null
            : () {
                showProductForm();
              },
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      body: SafeArea(child: buildProductContent()),
    );
  }

  Widget buildProductContent() {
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
                  foregroundColor: Colors.white,
                  minimumSize: const Size(120, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(12)),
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
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 56,
              color: const Color(0xFF791860).withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            const Text(
              'No products available.',
              style: TextStyle(
                color: Color(0xFF791860),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      onReorderItem: reorderProduct,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
      itemCount: productArray.length,
      itemBuilder: (context, index) {
        Map<String, dynamic> product = productArray[index];
        String name = (product['name'] ?? 'Product').toString();
        String category = (product['category'] ?? '').toString();
        String gender = (product['gender'] ?? '').toString();
        num price = product['price'] is num ? product['price'] as num : 0;

        return Card(
          key: ValueKey(product['productId']),
          margin: const EdgeInsets.only(bottom: 14),
          color: backgroundColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE8D8E0)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                  child: Container(
                    width: 90,
                    height: 110,
                    color: const Color(0xFFF7EAF2),
                    child: buildProductImage(product),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: Color(0xFF791860),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${category == 'dress' ? 'Dress' : 'Slippers'}'
                        ' • ${gender.isEmpty ? 'Unknown' : gender}',
                        style: const TextStyle(
                          color: Color(0xFF806D77),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '₹${price.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: Color(0xFF791860),
                        ),
                      ),
                      Text(
                        'Total stock: ${getTotalStock(product)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          IconButton(
                            tooltip: 'Edit product',
                            visualDensity: VisualDensity.compact,
                            onPressed: hasOrderChanges || isSavingOrder
                                ? null
                                : () {
                                    showProductForm(product: product);
                                  },
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: Color(0xFF791860),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Delete product',
                            visualDensity: VisualDensity.compact,
                            onPressed: hasOrderChanges || isSavingOrder
                                ? null
                                : () {
                                    confirmDeleteProduct(product);
                                  },
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Color(0xFFE53935),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.only(top: 36, left: 4),
                    child: Icon(
                      Icons.drag_handle,
                      color: Color(0xFF806D77),
                      size: 28,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> showProductForm({Map<String, dynamic>? product}) async {
    bool isEditing = product != null;

    String nameValue = (product?['name'] ?? '').toString();
    String priceValue = (product?['price'] ?? '').toString();
    String descriptionValue = (product?['description'] ?? '').toString();

    String selectedCategory = (product?['category'] ?? 'dress').toString();

    String selectedGender = (product?['gender'] ?? 'women').toString();

    List<Map<String, dynamic>> stockArray = <Map<String, dynamic>>[];

    List<Map<String, dynamic>> originalStockArray = <Map<String, dynamic>>[];

    dynamic existingStock = product?['stockArray'];

    if (existingStock is List) {
      for (dynamic item in existingStock) {
        if (item is Map) {
          Map<String, dynamic> stockItem = <String, dynamic>{
            'size': (item['size'] ?? '').toString().trim(),
            'quantity': int.tryParse((item['quantity'] ?? 0).toString()) ?? 0,
          };

          originalStockArray.add(stockItem);

          stockArray.add(<String, dynamic>{
            'size': stockItem['size'].toString(),
            'quantity': stockItem['quantity'].toString(),
          });
        }
      }
    }

    if (stockArray.isEmpty) {
      stockArray.add(<String, dynamic>{'size': '', 'quantity': '0'});
    }

    List<String> pictureArray = <String>[];
    dynamic existingPictures = product?['pictureArray'];

    if (existingPictures is List) {
      for (dynamic picture in existingPictures) {
        pictureArray.add(picture.toString());
      }
    }

    List<XFile> selectedPictureArray = <XFile>[];

    bool isSaving = false;
    String formError = '';

    isProductFormOpen = true;

    bool? wasSaved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: backgroundColor,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext sheetContext, StateSetter setModalState) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  8,
                  20,
                  MediaQuery.of(sheetContext).viewInsets.bottom + 20,
                ),
                child: SizedBox(
                  height: MediaQuery.of(sheetContext).size.height * 0.78,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEditing ? 'Edit Product' : 'Add Product',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF791860),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: ListView(
                          children: [
                            TextFormField(
                              initialValue: nameValue,
                              decoration: const InputDecoration(
                                labelText: 'Product name *',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                ),
                              ),
                              onChanged: (String value) {
                                nameValue = value;
                              },
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: selectedCategory,
                              decoration: const InputDecoration(
                                labelText: 'Category *',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'dress',
                                  child: Text('Dress'),
                                ),
                                DropdownMenuItem(
                                  value: 'slipper',
                                  child: Text('Slippers'),
                                ),
                              ],
                              onChanged: (String? value) {
                                if (value == null) {
                                  return;
                                }

                                setModalState(() {
                                  selectedCategory = value;
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: selectedGender,
                              decoration: const InputDecoration(
                                labelText: 'Gender *',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                ),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'men',
                                  child: Text('Men'),
                                ),
                                DropdownMenuItem(
                                  value: 'women',
                                  child: Text('Women'),
                                ),
                                DropdownMenuItem(
                                  value: 'kids',
                                  child: Text('Kids'),
                                ),
                              ],
                              onChanged: (String? value) {
                                if (value == null) {
                                  return;
                                }

                                setModalState(() {
                                  selectedGender = value;
                                });
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              initialValue: priceValue,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Price (₹) *',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                ),
                              ),
                              onChanged: (String value) {
                                priceValue = value;
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              initialValue: descriptionValue,
                              maxLines: 3,
                              decoration: const InputDecoration(
                                labelText: 'Description',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.all(
                                    Radius.circular(12),
                                  ),
                                ),
                              ),
                              onChanged: (String value) {
                                descriptionValue = value;
                              },
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Product pictures (maximum 4)',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (
                                  int index = 0;
                                  index < pictureArray.length;
                                  index++
                                )
                                  Stack(
                                    children: [
                                      Container(
                                        width: 75,
                                        height: 75,
                                        padding: const EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: const Color(0xFFE8D8E0),
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Image.network(
                                          getImageUrl(pictureArray[index]),
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                                return const Icon(
                                                  Icons.broken_image_outlined,
                                                );
                                              },
                                        ),
                                      ),
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: InkWell(
                                          onTap: () {
                                            setModalState(() {
                                              pictureArray.removeAt(index);
                                            });
                                          },
                                          child: const CircleAvatar(
                                            radius: 11,
                                            backgroundColor: Colors.red,
                                            child: Icon(
                                              Icons.close,
                                              size: 14,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                for (
                                  int index = 0;
                                  index < selectedPictureArray.length;
                                  index++
                                )
                                  Stack(
                                    children: [
                                      Container(
                                        width: 75,
                                        height: 75,
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: const Color(0xFFE8D8E0),
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          child: Image.file(
                                            File(
                                              selectedPictureArray[index].path,
                                            ),
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        right: 0,
                                        top: 0,
                                        child: InkWell(
                                          onTap: () {
                                            setModalState(() {
                                              selectedPictureArray.removeAt(
                                                index,
                                              );
                                            });
                                          },
                                          child: const CircleAvatar(
                                            radius: 11,
                                            backgroundColor: Colors.red,
                                            child: Icon(
                                              Icons.close,
                                              size: 14,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                if (pictureArray.length +
                                        selectedPictureArray.length <
                                    4)
                                  InkWell(
                                    onTap: () async {
                                      try {
                                        List<XFile> pickedArray =
                                            await imagePicker.pickMultiImage();

                                        if (!sheetContext.mounted ||
                                            pickedArray.isEmpty) {
                                          return;
                                        }

                                        int remainingCount =
                                            4 -
                                            pictureArray.length -
                                            selectedPictureArray.length;

                                        setModalState(() {
                                          selectedPictureArray.addAll(
                                            pickedArray.take(remainingCount),
                                          );
                                        });
                                      } catch (error) {
                                        if (!sheetContext.mounted) {
                                          return;
                                        }

                                        setModalState(() {
                                          formError =
                                              'Could not select pictures.';
                                        });
                                      }
                                    },
                                    child: Container(
                                      width: 75,
                                      height: 75,
                                      decoration: BoxDecoration(
                                        border: Border.all(
                                          color: const Color(0xFFB51E70),
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.add_photo_alternate_outlined,
                                        color: primaryColor,
                                        size: 30,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Size-wise stock *',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            for (
                              int index = 0;
                              index < stockArray.length;
                              index++
                            )
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: TextFormField(
                                        key: ValueKey('size_$index'),
                                        initialValue: stockArray[index]['size']
                                            .toString(),
                                        decoration: const InputDecoration(
                                          labelText: 'Size',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.all(
                                              Radius.circular(12),
                                            ),
                                          ),
                                          isDense: true,
                                        ),
                                        onChanged: (String value) {
                                          stockArray[index]['size'] = value;
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      flex: 2,
                                      child: TextFormField(
                                        key: ValueKey('quantity_$index'),
                                        initialValue:
                                            stockArray[index]['quantity']
                                                .toString(),
                                        keyboardType: TextInputType.number,
                                        decoration: const InputDecoration(
                                          labelText: 'Quantity',
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.all(
                                              Radius.circular(12),
                                            ),
                                          ),
                                          isDense: true,
                                        ),
                                        onChanged: (String value) {
                                          stockArray[index]['quantity'] = value;
                                        },
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Remove size',
                                      onPressed: stockArray.length == 1
                                          ? null
                                          : () {
                                              setModalState(() {
                                                stockArray.removeAt(index);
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
                            OutlinedButton.icon(
                              onPressed: () {
                                setModalState(() {
                                  stockArray.add(<String, dynamic>{
                                    'size': '',
                                    'quantity': '0',
                                  });
                                });
                              },
                              icon: const Icon(Icons.add),
                              label: const Text('Add another size'),
                            ),
                            if (formError.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(
                                formError,
                                style: const TextStyle(color: Colors.red),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  String name = nameValue.trim();
                                  double? price = double.tryParse(
                                    priceValue.trim(),
                                  );

                                  if (name.isEmpty) {
                                    setModalState(() {
                                      formError =
                                          'Please enter a product name.';
                                    });
                                    return;
                                  }

                                  if (price == null || price < 0) {
                                    setModalState(() {
                                      formError =
                                          'Enter a valid non-negative price.';
                                    });
                                    return;
                                  }

                                  List<Map<String, dynamic>> cleanedStockArray =
                                      <Map<String, dynamic>>[];

                                  for (Map<String, dynamic> item
                                      in stockArray) {
                                    String size = item['size']
                                        .toString()
                                        .trim();
                                    int? quantity = int.tryParse(
                                      item['quantity'].toString(),
                                    );

                                    if (size.isEmpty ||
                                        quantity == null ||
                                        quantity < 0) {
                                      setModalState(() {
                                        formError =
                                            'Enter a valid size and quantity.';
                                      });
                                      return;
                                    }

                                    cleanedStockArray.add(<String, dynamic>{
                                      'size': size,
                                      'quantity': quantity,
                                    });
                                  }

                                  setModalState(() {
                                    isSaving = true;
                                    formError = '';
                                  });

                                  try {
                                    List<String> finalPictureArray =
                                        List<String>.from(pictureArray);

                                    String uploadSessionId = DateTime.now()
                                        .microsecondsSinceEpoch
                                        .toString();

                                    for (XFile selectedPicture
                                        in selectedPictureArray) {
                                      String uploadedPicture =
                                          await UploadService.uploadProductPicture(
                                            filePath: selectedPicture.path,
                                            productName: name,
                                            uploadSessionId: uploadSessionId,
                                          );

                                      finalPictureArray.add(uploadedPicture);
                                    }

                                    Map<String, dynamic> productData =
                                        <String, dynamic>{
                                          'name': name,
                                          'category': selectedCategory,
                                          'gender': selectedGender,
                                          'price': price,
                                          'description': descriptionValue
                                              .trim(),
                                          'pictureArray': finalPictureArray,
                                        };

                                    if (isEditing) {
                                      bool isStockChanged =
                                          cleanedStockArray.length !=
                                          originalStockArray.length;

                                      if (!isStockChanged) {
                                        for (
                                          int index = 0;
                                          index < cleanedStockArray.length;
                                          index++
                                        ) {
                                          String updatedSize =
                                              cleanedStockArray[index]['size']
                                                  .toString()
                                                  .trim();

                                          int updatedQuantity =
                                              cleanedStockArray[index]['quantity']
                                                  as int;

                                          String originalSize =
                                              originalStockArray[index]['size']
                                                  .toString()
                                                  .trim();

                                          int originalQuantity =
                                              originalStockArray[index]['quantity']
                                                  as int;

                                          if (updatedSize != originalSize ||
                                              updatedQuantity !=
                                                  originalQuantity) {
                                            isStockChanged = true;
                                            break;
                                          }
                                        }
                                      }

                                      if (isStockChanged) {
                                        productData['stockArray'] =
                                            cleanedStockArray;
                                      }

                                      int? expectedStockVersion;

                                      if (isStockChanged) {
                                        expectedStockVersion = int.tryParse(
                                          (product['stockVersion'] ?? 0)
                                              .toString(),
                                        );

                                        if (expectedStockVersion == null ||
                                            expectedStockVersion < 0) {
                                          setModalState(() {
                                            isSaving = false;
                                            formError = 'Invalid stock version. Refresh the product list and try again.';
                                          });
                                          return;
                                        }
                                      }

                                      await AdminProductService.updateProduct(
                                        productId: product['productId']
                                            .toString(),
                                        updateData: productData,
                                        expectedStockVersion:
                                            expectedStockVersion,
                                      );
                                    }

                                    if (!isEditing) {
                                      productData['stockArray'] =
                                          cleanedStockArray;

                                      await AdminProductService.createProduct(
                                        product: productData,
                                      );
                                    }

                                    if (!sheetContext.mounted) {
                                      return;
                                    }

                                    Navigator.of(sheetContext).pop(true);
                                  } catch (error) {
                                    if (!sheetContext.mounted) {
                                      return;
                                    }

                                    setModalState(() {
                                      isSaving = false;
                                      formError = error.toString().replaceFirst(
                                        'Exception: ',
                                        '',
                                      );
                                    });
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(double.infinity, 50),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.all(
                                Radius.circular(12),
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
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
                              : Text(
                                  isEditing ? 'Save Changes' : 'Create Product',
                                ),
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
    );

    isProductFormOpen = false;

    if (wasSaved != true) {
      await loadPendingProductRefresh();
      return;
    }

    pendingProductRefresh = false;
    await loadProductArray();

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isEditing
              ? 'Product updated successfully.'
              : 'Product created successfully.',
        ),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> confirmDeleteProduct(Map<String, dynamic> product) async {
    String name = (product['name'] ?? 'this product').toString();

    bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Delete product?'),
          content: Text(
            'Are you sure you want to delete "$name"? '
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF791860),
              ),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
              ),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) {
      return;
    }

    isDeletingProduct = true;

    try {
      await AdminProductService.deleteProduct(
        productId: (product['productId'] ?? '').toString(),
      );

      isDeletingProduct = false;
      pendingProductRefresh = false;
      await loadProductArray();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product deleted successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (error) {
      isDeletingProduct = false;
      await loadPendingProductRefresh();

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
}

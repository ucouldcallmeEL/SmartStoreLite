import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:smart_store_lite/common/dio/app_exception.dart';
import 'package:smart_store_lite/data/models/api_product.dart';
import 'package:smart_store_lite/data/models/product.dart';
import 'package:smart_store_lite/data/services/open_food_facts_api.dart';
import 'package:smart_store_lite/theme/app_spacing.dart';

import 'prouct_image.dart';

class ProductDetailsForm extends StatefulWidget {
  final Product? product;
  final OpenFoodFactsApi? api;
  final void Function(Product) onSave;

  const ProductDetailsForm({
    super.key,
    required this.product,
    required this.api,
    required this.onSave,
  });

  @override
  State<ProductDetailsForm> createState() => _ProductDetailsFormState();
}

class _ProductDetailsFormState extends State<ProductDetailsForm> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _brandController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _categoryController = TextEditingController();
  final _barcodeController = TextEditingController();
  final _priceController = TextEditingController();
  Map<String, TextEditingController> _stockControllers = {};

  bool _isEditing = false;
  bool _isFetching = false;
  late final OpenFoodFactsApi _api;

  @override
  void initState() {
    super.initState();
    _api = widget.api ?? OpenFoodFactsApi();
    _isEditing = widget.product == null;
    _loadProduct();
  }

  @override
  void didUpdateWidget(ProductDetailsForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product != widget.product) {
      _isEditing = widget.product == null;
      _loadProduct();
    }
  }

  void _loadProduct() {
    for (final controller in _stockControllers.values) {
      controller.dispose();
    }
    _stockControllers = {};

    final product = widget.product;

    if (product == null) {
      _nameController.clear();
      _brandController.clear();
      _imageUrlController.clear();
      _categoryController.clear();
      _barcodeController.clear();
      _priceController.clear();
      return;
    }

    _nameController.text = product.name;
    _brandController.text = product.brand;
    _imageUrlController.text = product.imageURL;
    _categoryController.text = product.category;
    _barcodeController.text = product.barcode;
    _priceController.text = product.price.toString();

    _stockControllers = {
      for (final entry in product.stock.entries)
        entry.key: TextEditingController(text: entry.value.toString()),
    };
  }

  Future<void> _fetchByBarcode() async {
    final barcode = _barcodeController.text.trim();
    if (barcode.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter a barcode first.')));
      return;
    }

    setState(() {
      _isFetching = true;
    });

    try {
      final ApiProduct? result = await _api.fetchByBarcode(barcode);

      if (!mounted) return;

      if (result == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Product not found. Enter details manually or recheck barcode.',
            ),
          ),
        );
        return;
      }

      setState(() {
        if (result.name != null) _nameController.text = result.name!;
        if (result.brand != null) _brandController.text = result.brand!;
        if (result.imageURL != null)
          _imageUrlController.text = result.imageURL!;
        if (result.category != null)
          _categoryController.text = result.category!;
        _barcodeController.text = result.barcode;
      });
    } on AppException catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message)));
    } on DioException {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('An unkown error occured, try again later.'),
        ),
      );
      return;
    } finally {
      if (mounted) {
        setState(() {
          _isFetching = false;
        });
      }
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final updatedProduct = Product(
      _barcodeController.text.trim(),
      _nameController.text.trim(),
      _brandController.text.trim(),
      _imageUrlController.text.trim(),
      _categoryController.text.trim(),
      double.parse(_priceController.text.trim()),
      {
        for (final entry in _stockControllers.entries)
          entry.key: int.parse(entry.value.text.trim()),
      },
    );
    widget.onSave(updatedProduct);
    if (mounted && widget.product != null) {
      setState(() {
        _isEditing = false;
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _imageUrlController.dispose();
    _categoryController.dispose();
    _barcodeController.dispose();
    _priceController.dispose();

    for (final controller in _stockControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Product? product = widget.product;
    final isAdding = product == null;
    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(
            height: 150,
            child: ValueListenableBuilder<TextEditingValue>(
              valueListenable: _imageUrlController,
              builder: (context, value, _) =>
                  ProductImage(imageUrl: value.text, fit: BoxFit.contain),
            ),
          ),
          _isEditing || isAdding
              ? Form(
                  key: _formKey,
                  child: ListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.all(
                      Theme.of(context).extension<AppSpacing>()!.medium,
                    ),

                    children: [
                      TextFormField(
                        controller: _nameController,
                        decoration: InputDecoration(label: Text('Name')),
                        validator: (value) => Validators.validateName(value),
                      ),
                      TextFormField(
                        controller: _brandController,
                        decoration: InputDecoration(label: Text('Brand')),
                      ),
                      TextFormField(
                        controller: _categoryController,
                        decoration: InputDecoration(label: Text('Category')),
                        validator: (value) =>
                            Validators.validateCategory(value),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _barcodeController,
                              decoration: InputDecoration(
                                label: Text('Barcode'),
                              ),
                              validator: (value) =>
                                  Validators.validateBarcode(value),
                            ),
                          ),
                          SizedBox(
                            width: Theme.of(
                              context,
                            ).extension<AppSpacing>()!.small,
                          ),
                          IconButton(
                            onPressed: _isFetching ? null : _fetchByBarcode,
                            icon: _isFetching
                                ? SizedBox(
                                    height: Theme.of(
                                      context,
                                    ).extension<AppSpacing>()!.medium,

                                    width: Theme.of(
                                      context,
                                    ).extension<AppSpacing>()!.medium,
                                    child: CircularProgressIndicator(),
                                  )
                                : Icon(Icons.search),
                          ),
                        ],
                      ),
                      TextFormField(
                        controller: _imageUrlController,
                        decoration: InputDecoration(label: Text('Image URL')),
                      ),
                      TextFormField(
                        controller: _priceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Price'),
                        validator: (value) => Validators.validatePrice(value),
                      ),
                      SizedBox(
                        height: Theme.of(
                          context,
                        ).extension<AppSpacing>()!.medium,
                      ),
                      if (!isAdding)
                        Text(
                          'Stock by location',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      for (final entry in _stockControllers.entries)
                        TextFormField(
                          controller: entry.value,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(labelText: entry.key),
                          validator: (value) {
                            final quantity = int.tryParse(value?.trim() ?? '');
                            if (quantity == null || quantity < 0) {
                              return 'Enter a whole number of 0 or more';
                            }
                            return null;
                          },
                        ),
                      SizedBox(
                        height: Theme.of(
                          context,
                        ).extension<AppSpacing>()!.medium,
                      ),

                      ElevatedButton(onPressed: _save, child: Text('Save')),
                      TextButton(
                        onPressed: () {
                          if (widget.product == null) {
                            Navigator.pop(context);
                            return;
                          }
                          setState(() {
                            _isEditing = false;
                          });
                          _loadProduct();
                        },
                        child: const Text('Cancel'),
                      ),
                    ],
                  ),
                )
              : ListView(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.all(
                    Theme.of(context).extension<AppSpacing>()!.small,
                  ),
                  children: [
                    Text(
                      'Name:',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(product.name),
                    Text(
                      'Brand:',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(product.brand),
                    Text(
                      'Category:',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(product.category),
                    Text(
                      'Barcode:',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(product.barcode),
                    Text(
                      'Price:',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    Text(product.price.toString()),
                    SizedBox(
                      height: Theme.of(context).extension<AppSpacing>()!.medium,
                    ),
                    Text(
                      'Stock by location',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    for (var entry in product.stock.entries)
                      Text('${entry.key} : ${entry.value}'),
                    SizedBox(
                      height: Theme.of(context).extension<AppSpacing>()!.medium,
                    ),
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _isEditing = true;
                        });
                      },
                      child: Text('Edit'),
                    ),
                  ],
                ),
        ],
      ),
    );
  }
}

class Validators {
  static String? validateName(String? name) {
    return name == null || name.trim().isEmpty ? 'Name is required' : null;
  }

  static String? validateBarcode(String? barcode) {
    return barcode == null || barcode.trim().isEmpty
        ? 'Barcode is required'
        : null;
  }

  static String? validateCategory(String? category) {
    return category == null || category.trim().isEmpty
        ? 'Category is required'
        : null;
  }

  static String? validatePrice(String? value) {
    final price = double.tryParse(value?.trim() ?? '');
    if (price == null || price <= 0) {
      return 'Enter a price greater than zero';
    }
    return null;
  }
}

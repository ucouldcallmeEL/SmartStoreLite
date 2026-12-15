import 'package:flutter/material.dart';
import 'package:smart_store_lite/widgets/product_details_form.dart';
import 'package:smart_store_lite/data/models/product.dart';
import 'package:smart_store_lite/data/services/open_food_facts_api.dart';

class ProductDetailsScreen extends StatelessWidget {
  final Product? product;
  final OpenFoodFactsApi api;
  final Future<void> Function(Product) onSave;
  final String title;

  const ProductDetailsScreen.add({
    super.key,
    this.product = null,
    required this.api,
    required this.onSave,
    this.title = 'Add Product',
  });

  const ProductDetailsScreen.edit({
    super.key,
    required this.product,
    required this.api,
    required this.onSave,
    this.title = 'Product Details',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), elevation: 10.0),
      body: ProductDetailsForm(
        key: ValueKey(product?.barcode ?? 'newProduct'),
        product: product,
        api: api,
        onSave: (updatedProduct) async {
          await onSave(updatedProduct);
          if (context.mounted) Navigator.pop(context);
        },
      ),
    );
  }
}

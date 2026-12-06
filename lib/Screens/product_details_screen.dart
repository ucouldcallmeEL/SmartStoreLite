import 'package:flutter/material.dart';
import 'package:smart_store_lite/Screens/product_details_form.dart';
import 'package:smart_store_lite/resources/product.dart';

class ProductDetailsScreen extends StatelessWidget {
  final Product product;
  final void Function(Product) onSave;

  const ProductDetailsScreen({
    super.key,
    required this.product,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Product Details'), elevation: 10.0),
      body: ProductDetailsForm(
        key: ValueKey(product.barcode),
        product: product,
        onSave: (updatedProduct) {
          onSave(updatedProduct);
          Navigator.pop(context);
        },
      ),
    );
  }
}

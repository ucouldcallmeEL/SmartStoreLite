import 'package:flutter/material.dart';

class ProductImage extends StatelessWidget {
  final String? imageUrl;
  final double? size;
  final BoxFit fit;

  const ProductImage({
    super.key,
    required this.imageUrl,
    this.size,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim() ?? '';

    return Image.network(
      url,
      width: size,
      height: size,
      fit: fit,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return SizedBox(child: CircularProgressIndicator());
      },
      errorBuilder: (context, error, stackTrace) {
        return SizedBox(
          width: size,
          height: size,
          child: Center(child: Icon(Icons.image_not_supported_outlined)),
        );
      },
    );
  }
}

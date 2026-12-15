class ApiProduct {
  // name, brand, image, category, barcode, price and quantity
  final String barcode;
  final String? name;
  final String? brand;
  final String? imageURL;
  final String? category;

  const ApiProduct({
    required this.barcode,
    this.name,
    this.brand,
    this.imageURL,
    this.category,
  });

  factory ApiProduct.fromJson(
    Map<String, dynamic> json, {
    required String barcode,
  }) {
    return ApiProduct(
      barcode: barcode,
      name: _optionalString(json['product_name']),
      brand: _optionalString(json['brands']),
      imageURL: _optionalString(json['image_url']),
      category: _optionalString(json['categories']),
    );
  }

  static String? _optionalString(Object? value) {
    if (value is! String) return null;

    final text = value.trim();
    return text.isEmpty ? null : text;
  }
}

class Product {
  final String barcode;
  final String name;
  final String brand;
  final String imageURL;
  final String category;
  final double price;
  final Map<String, int> stock;
  final String? id;

  const Product(
    this.barcode,
    this.name,
    this.brand,
    this.imageURL,
    this.category,
    this.price,
    this.stock, {
    this.id,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'barcode': barcode.trim(),
      'name': name.trim(),
      'brand': brand.trim().isEmpty ? null : brand.trim(),
      'image_url': imageURL.trim().isEmpty ? null : imageURL.trim(),
      'category': category.trim().isEmpty ? null : category.trim(),
      'price_piastres': (price * 100).round(),
    };
  }

  factory Product.fromMap(
    Map<String, dynamic> map, {
    required Map<String, int> stock,
  }) {
    return Product(
      map['barcode'] as String,
      map['name'] as String,
      map['brand'] as String? ?? '',
      map['image_url'] as String? ?? '',
      map['category'] as String? ?? '',
      (map['price_piastres'] as int) / 100,
      stock,
      id: map['id'] as String,
    );
  }
}

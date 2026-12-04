class Product {
  // name, brand, image, category, barcode, price and quantity
  final String name;
  final String brand;
  final String imageURL;
  final String category;
  final String barcode;
  final double price;
  final Map<String, int> stock;

  const Product(
    this.name,
    this.brand,
    this.imageURL,
    this.category,
    this.barcode,
    this.price,
    this.stock,
  );
}

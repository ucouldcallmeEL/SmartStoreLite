class Product {
  // name, brand, image, category, barcode, price and quantity
  final String barcode;

  final String name;
  final String brand;
  final String imageURL;
  final String category;
  final double price;
  final Map<String, int> stock;

  const Product(
    this.barcode,
    this.name,
    this.brand,
    this.imageURL,
    this.category,
    this.price,
    this.stock,
  );

  // factory Product.fromJson(
  //   Map<String, dynamic> json, {
  //   required String barcode,
  // }) {
  //   return Product(
  //     barcode: barcode,
  //     name: json['product_name'].trim() as String,
  //     brand: json['brands'].trim() as String,
  //     imageURL: json['image_url'].trim() as String,
  //     category: json['categories'].trim() as String,
  //   );
  // }
}

import 'package:smart_store_lite/resources/Product.dart';

class Products {
  static final List<Product> products = [
    Product(
      'Whole Milk (1 L)',
      'North Dairy',
      '',
      'Dairy',
      '2000000000015',
      1.89,
      {'Store': 12, 'Warehouse': 36},
    ),
    Product(
      'Cheddar Cheese (200 g)',
      'Farmhouse',
      '',
      'Dairy',
      '2000000000022',
      3.49,
      {'Store': 5, 'Warehouse': 18},
    ),
    Product(
      'Bananas (1 kg)',
      'Fresh Market',
      '',
      'Produce',
      '2000000000039',
      1.29,
      {'Store': 0, 'Warehouse': 10},
    ),
    Product(
      'Red Apples (1 kg)',
      'Orchard Select',
      '',
      'Produce',
      '2000000000046',
      2.99,
      {'Store': 18, 'Warehouse': 42},
    ),
    Product(
      'Whole Grain Bread',
      'Daily Bake',
      '',
      'Bakery',
      '2000000000053',
      2.49,
      {'Store': 3, 'Warehouse': 8},
    ),
    Product(
      'Sparkling Water (1.5 L)',
      'Clear Spring',
      '',
      'Beverages',
      '2000000000060',
      0.99,
      {'Store': 24, 'Warehouse': 60},
    ),
    Product(
      'Penne Pasta (500 g)',
      'Golden Grain',
      '',
      'Pantry',
      '2000000000077',
      1.59,
      {'Store': 9, 'Warehouse': 48},
    ),
    Product(
      'Potato Chips',
      'Crunch Time',
      '',
      'Snacks',
      '2000000000084',
      2.19,
      {'Store': 7, 'Warehouse': 22},
    ),
  ];

  static Set<String> getCategories() {
    Set<String> result = {};
    for (var p in products) {
      result.add(p.category);
    }
    return result;
  }

  static Set<String> getLocations() {
    Set<String> result = {};
    for (var p in products) {
      for (var l in p.stock.keys.toList()) {
        result.add(l);
      }
    }
    return result;
  }
}

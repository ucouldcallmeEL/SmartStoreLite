import 'package:smart_store_lite/data/models/product.dart';

class Products {
  static final List<Product> products = [
    Product(
      '2000000000015',
      'Whole Milk (1 L)',
      'North Dairy',
      'https://images.unsplash.com/photo-1550583724-b2692b85b150?auto=format&fit=crop&w=400&q=80',
      'Dairy',
      1.89,
      {'Store': 12, 'Warehouse': 36},
    ),
    Product(
      '2000000000022',
      'Cheddar Cheese (200 g)',
      'Farmhouse',
      'https://images.unsplash.com/photo-1486297678162-eb2a19b0a32d?auto=format&fit=crop&w=400&q=80',
      'Dairy',
      3.49,
      {'Store': 5, 'Warehouse': 18},
    ),
    Product(
      '2000000000039',
      'Bananas (1 kg)',
      'Fresh Market',
      'https://images.unsplash.com/photo-1571771894821-ce9b6c11b08e?auto=format&fit=crop&w=400&q=80',
      'Produce',
      1.29,
      {'Store': 0, 'Warehouse': 10},
    ),
    Product(
      '2000000000046',
      'Red Apples (1 kg)',
      'Orchard Select',
      'https://images.unsplash.com/photo-1560806887-1e4cd0b6cbd6?auto=format&fit=crop&w=400&q=80',
      'Produce',
      2.99,
      {'Store': 18, 'Warehouse': 42},
    ),
    Product(
      '2000000000053',
      'Whole Grain Bread',
      'Daily Bake',
      'https://images.unsplash.com/photo-1509440159596-0249088772ff?auto=format&fit=crop&w=400&q=80',
      'Bakery',
      2.49,
      {'Store': 3, 'Warehouse': 8},
    ),
    Product(
      '2000000000060',
      'Sparkling Water (1.5 L)',
      'Clear Spring',
      'https://images.unsplash.com/photo-1523362628745-0c100150b504?auto=format&fit=crop&w=400&q=80',
      'Beverages',
      0.99,
      {'Store': 24, 'Warehouse': 60},
    ),
    Product(
      '2000000000077',
      'Penne Pasta (500 g)',
      'Golden Grain',
      'https://images.unsplash.com/photo-1551183053-bf91a1d81141?auto=format&fit=crop&w=400&q=80',
      'Pantry',
      1.59,
      {'Store': 9, 'Warehouse': 48},
    ),
    Product(
      '2000000000084',
      'Potato Chips',
      'Crunch Time',
      'https://images.unsplash.com/photo-1566478989037-eec170784d0b?auto=format&fit=crop&w=400&q=80',
      'Snacks',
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

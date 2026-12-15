import 'package:flutter/material.dart';
import 'package:smart_store_lite/Screens/filter_and_sort_screen.dart';
import 'package:smart_store_lite/data/demo_inventory.dart';
import 'package:smart_store_lite/data/product_repository.dart';
import 'package:smart_store_lite/widgets/product_details_form.dart';
import 'package:smart_store_lite/Screens/product_details_screen.dart';
import 'package:smart_store_lite/data/models/product.dart';
// import 'package:smart_store_lite/resources/products.dart';
import 'package:smart_store_lite/theme/app_spacing.dart';
import 'package:smart_store_lite/widgets/product_image.dart';

import '../data/services/open_food_facts_api.dart';

class Productsscreen extends StatefulWidget {
  const Productsscreen({super.key});

  @override
  State<Productsscreen> createState() => _ProductsscreenState();
}

class _ProductsscreenState extends State<Productsscreen> {
  List<Product> _products = [];
  bool _isLoading = true;
  String? _loadError;
  bool _showSearchBar = false;
  String _searchQuery = '';
  String? _selectedCategory;
  String? _selectedLocation;
  ProductSort _selectedSort = ProductSort.nameAscending;
  Product? _selectedProduct;
  List<Product> _filteredProducts = [];
  late final OpenFoodFactsApi _api = OpenFoodFactsApi();
  ProductRepository? _repository;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final db = await openInventoryDatabase();
      final repository = ProductRepository(db);
      final products = await repository.getAllProductsWithStock();

      if (!mounted) return;
      setState(() {
        _repository = repository;
        _products = products;
        _isLoading = false;
      });
      _filterProducts();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadError = 'Could not load products: $error';
        _isLoading = false;
      });
    }
  }

  void _toggleShowSearchBar() {
    setState(() {
      _showSearchBar = !_showSearchBar;
    });
    if (!_showSearchBar) {
      _searchQuery = '';
      _filterProducts();
    }
  }

  Future<void> _openFilterAndSort() async {
    final selection = await showModalBottomSheet<FilterOptions>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FilterAndSortScreen(
        initialSelection: FilterOptions(
          category: _selectedCategory,
          location: _selectedLocation,
          sort: _selectedSort,
        ),
      ),
    );

    if (!mounted || selection == null) return;

    _selectedCategory = selection.category;
    _selectedLocation = selection.location;
    _selectedSort = selection.sort;
    _filterProducts();
  }

  void _filterProducts() {
    List<Product> result = [];
    for (var p in _products) {
      final nameMatch =
          _searchQuery.isEmpty ||
          p.name.toLowerCase().contains(_searchQuery.toLowerCase());
      final locationMatch =
          _selectedLocation == null || p.stock.containsKey(_selectedLocation);
      final categoryMatch =
          _selectedCategory == null || p.category == _selectedCategory;
      if (nameMatch && locationMatch && categoryMatch) result.add(p);
    }

    switch (_selectedSort) {
      case ProductSort.nameAscending:
        result.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
      case ProductSort.priceLowToHigh:
        result.sort((a, b) => a.price.compareTo(b.price));
      case ProductSort.priceHighToLow:
        result.sort((a, b) => b.price.compareTo(a.price));
    }
    setState(() {
      _filteredProducts = result;
    });
  }

  void _openProduct(Product product, bool wideLayout) {
    if (wideLayout) {
      setState(() => _selectedProduct = product);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProductDetailsScreen.edit(
          product: product,
          api: _api,
          onSave: (updatedProduct) => _updateProduct(product, updatedProduct),
        ),
      ),
    );
  }

  Future<void> _updateProduct(
    Product oldProduct,
    Product updatedProduct,
  ) async {
    if (_repository == null) throw StateError('Products are not loaded.');

    final saved = await _repository!.saveProduct(updatedProduct);

    if (!mounted) return;

    final index = _products.indexWhere(
      (product) => product.barcode == oldProduct.barcode,
    );
    if (index == -1) throw StateError('This product is no longer in the list.');

    _products[index] = saved;
    _selectedProduct = saved;
    _filterProducts();
  }

  Future<void> _addProduct(Product product) async {
    if (_repository == null) throw StateError('Products are not loaded.');

    final saved = await _repository!.saveProduct(product);

    if (!mounted) return;

    _products.add(saved);
    _filterProducts();
  }

  @override
  Widget build(BuildContext context) {
    final isWide = MediaQuery.sizeOf(context).width >= 600;

    Widget products = _filteredProducts.isEmpty
        ? const Center(child: Text('No products found'))
        : ListView.builder(
            itemCount: _filteredProducts.length,
            itemBuilder: (context, index) {
              final p = _filteredProducts[index];
              final quantity = _selectedLocation == null
                  ? p.stock.values.fold<int>(0, (total, q) => total + q)
                  : p.stock[_selectedLocation];
              return ListTile(
                leading: ProductImage(imageUrl: p.imageURL, size: 60),
                title: Text(p.name),
                subtitle: Text(
                  'Brand: ${p.brand}, Category: ${p.category}, Quantity: $quantity',
                ),
                trailing: Icon(Icons.arrow_forward_ios),
                onTap: () => _openProduct(p, isWide),
              );
            },
          );

    return Scaffold(
      appBar: AppBar(
        centerTitle: _showSearchBar,
        title: _showSearchBar
            ? TextField(
                // key: _searchBarKey,
                // controller: _searchBarController,
                decoration: InputDecoration(
                  hintText: "Search products",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.all(Radius.circular(20)),
                  ),
                  isDense: true,
                ),
                onSubmitted: (value) {
                  _searchQuery = value;
                  _filterProducts();
                },
              )
            : Text("All Products"),
        actions: [
          IconButton(
            onPressed: () => _toggleShowSearchBar(),
            icon: _showSearchBar ? Icon(Icons.close) : Icon(Icons.search),
          ),
          if (!_showSearchBar)
            IconButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) =>
                      ProductDetailsScreen.add(onSave: _addProduct, api: _api),
                ),
              ),
              icon: Icon(Icons.add),
            ),
        ],
        elevation: 10.0,
      ),
      floatingActionButton: ElevatedButton(
        onPressed: () => _openFilterAndSort(),
        child: Text("Filter | Sort"),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _loadError != null
          ? Center(child: Text(_loadError!))
          : isWide
          ? Row(
              spacing: Theme.of(context).extension<AppSpacing>()!.medium,
              children: [
                Expanded(child: products),
                Expanded(
                  child: _selectedProduct == null
                      ? const Center(child: Text('Select a product'))
                      : ProductDetailsForm(
                          product: _selectedProduct!,
                          api: _api,
                          onSave: (updatedProduct) =>
                              _updateProduct(_selectedProduct!, updatedProduct),
                        ),
                ),
              ],
            )
          : products,
    );
  }
}

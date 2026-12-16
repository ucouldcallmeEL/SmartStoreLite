import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:smart_store_lite/Screens/filter_and_sort_screen.dart';
import 'package:smart_store_lite/data/api_cache_repository.dart';
import 'package:smart_store_lite/data/db_helper.dart';
import 'package:smart_store_lite/data/demo_inventory.dart';
import 'package:smart_store_lite/data/product_repository.dart';
import 'package:smart_store_lite/data/sync/sync_worker.dart';
import 'package:smart_store_lite/widgets/product_details_form.dart';
import 'package:smart_store_lite/Screens/product_details_screen.dart';
import 'package:smart_store_lite/data/models/product.dart';
import 'package:smart_store_lite/theme/app_spacing.dart';
import 'package:smart_store_lite/widgets/product_image.dart';

import '../data/services/open_food_facts_api.dart';

class Productsscreen extends StatefulWidget {
  const Productsscreen({super.key});

  @override
  State<Productsscreen> createState() => _ProductsscreenState();
}

class _ProductsscreenState extends State<Productsscreen>
    with WidgetsBindingObserver {
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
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
  late final OpenFoodFactsApi _api = OpenFoodFactsApi(
    cache: ApiCacheRepository(DBHelper.shared.database),
  );
  ProductRepository? _repository;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        unawaited(_syncAndRefresh());
      }
    });
    _loadProducts();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncAndRefresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    final subscription = _connectivitySubscription;
    if (subscription != null) unawaited(subscription.cancel());
    super.dispose();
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
      unawaited(_syncAndRefresh());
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
    if (_repository == null) return;
    try {
      final cats = await _repository!.getCategories();
      final locs = await _repository!.getLocations();
      if (!mounted) return;
      final selection = await showModalBottomSheet<FilterOptions>(
        context: context,
        isScrollControlled: true,
        builder: (_) => FilterAndSortScreen(
          initialSelection: FilterOptions(
            category: _selectedCategory,
            location: _selectedLocation,
            sort: _selectedSort,
          ),
          categories: cats,
          locations: locs,
        ),
      );

      if (!mounted || selection == null) return;

      _selectedCategory = selection.category;
      _selectedLocation = selection.location;
      _selectedSort = selection.sort;
      _filterProducts();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not load filter options: $error')),
      );
    }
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
    unawaited(_syncAndRefresh());
  }

  Future<void> _addProduct(Product product) async {
    if (_repository == null) throw StateError('Products are not loaded.');

    final saved = await _repository!.saveProduct(product);

    if (!mounted) return;

    _products.add(saved);
    _filterProducts();
    unawaited(_syncAndRefresh());
  }

  Future<void> _syncAndRefresh() async {
    if (_repository == null) return;

    try {
      final worker = SyncWorker.shared;
      await worker.syncNow();
      final syncError = worker.lastError;
      if (syncError != null) throw syncError;

      final freshProducts = await _repository!.getAllProductsWithStock();
      if (!mounted) return;

      setState(() {
        _products = freshProducts;
        final selectedId = _selectedProduct?.id;
        if (selectedId != null) {
          // _selectedProduct = freshProducts.firstWhere(
          //   (p) => p.id == selectedId,
          // );
          for (var product in freshProducts) {
            if (product.id == selectedId) {
              _selectedProduct = product;
              break;
            }
          }
        }
      });
      _filterProducts();

      if (worker.lastConflicts > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Some changes have sync conflicts. Your local changes are preserved.',
            ),
          ),
        );
      }
    } on FirebaseException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved locally; cloud sync is pending (${error.code}).',
          ),
        ),
      );
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Product sync data is invalid: $error')),
      );
    }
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

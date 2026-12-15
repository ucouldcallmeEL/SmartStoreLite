import 'package:flutter/material.dart';
import 'package:smart_store_lite/theme/app_spacing.dart';

enum ProductSort { nameAscending, priceLowToHigh, priceHighToLow }

class FilterOptions {
  final String? category;
  final String? location;
  final ProductSort sort;
  const FilterOptions({
    this.category,
    this.location,
    this.sort = ProductSort.nameAscending,
  });
}

class FilterAndSortScreen extends StatefulWidget {
  final FilterOptions initialSelection;
  final List<String> categories;
  final List<String> locations;

  FilterAndSortScreen({
    super.key,
    required this.initialSelection,
    required this.categories,
    required this.locations,
  });

  @override
  State<FilterAndSortScreen> createState() => _FilterAndSortScreenState();
}

class _FilterAndSortScreenState extends State<FilterAndSortScreen> {
  String? _selectedCategory;
  String? _selectedLocation;
  ProductSort _selectedSort = ProductSort.nameAscending;
  List<String> _categories = [];
  List<String> _locations = [];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialSelection.category;
    _selectedLocation = widget.initialSelection.location;
    _selectedSort = widget.initialSelection.sort;
    _categories = widget.categories;
    _locations = widget.locations;
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> categoryList = [
      ListTile(
        dense: true,
        leading: _selectedCategory == null
            ? Icon(Icons.circle, color: Theme.of(context).colorScheme.primary)
            : Icon(Icons.circle_outlined),
        title: Text("All categories"),
        onTap: () => setState(() => _selectedCategory = null),
      ),
    ];
    final List<Widget> locationList = [
      ListTile(
        dense: true,
        leading: _selectedLocation == null
            ? Icon(Icons.circle, color: Theme.of(context).colorScheme.primary)
            : Icon(Icons.circle_outlined),
        title: Text("All locatiions"),
        onTap: () => setState(() => _selectedLocation = null),
      ),
    ];
    final sortLabels = <ProductSort, String>{
      ProductSort.nameAscending: 'Name (A-Z)',
      ProductSort.priceLowToHigh: 'Price (low to high)',
      ProductSort.priceHighToLow: 'Price (high to low)',
    };
    final List<Widget> sortList = [];
    for (var c in _categories) {
      categoryList.add(
        ListTile(
          dense: true,
          leading: c == _selectedCategory
              ? Icon(Icons.circle, color: Theme.of(context).colorScheme.primary)
              : Icon(Icons.circle_outlined),
          title: Text(c),
          onTap: () => setState(() => _selectedCategory = c),
        ),
      );
    }
    for (var l in _locations) {
      locationList.add(
        ListTile(
          dense: true,
          leading: l == _selectedLocation
              ? Icon(Icons.circle, color: Theme.of(context).colorScheme.primary)
              : Icon(Icons.circle_outlined),
          title: Text(l),
          onTap: () => setState(() => _selectedLocation = l),
        ),
      );
    }
    for (var s in sortLabels.entries) {
      sortList.add(
        ListTile(
          dense: true,
          leading: s.key == _selectedSort
              ? Icon(Icons.circle, color: Theme.of(context).colorScheme.primary)
              : Icon(Icons.circle_outlined),
          title: Text(s.value),
          onTap: () => setState(() => _selectedSort = s.key),
        ),
      );
    }
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Padding(
          padding: EdgeInsets.all(
            Theme.of(context).extension<AppSpacing>()!.small,
          ),
          child: Column(
            spacing: Theme.of(context).extension<AppSpacing>()!.small,
            children: [
              Text("Filter and Sort"),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.all(
                    Theme.of(context).extension<AppSpacing>()!.small,
                  ),
                  children: [
                    const Text('Filter by Category'),
                    ...categoryList,
                    const Text('Filter by Location'),
                    ...locationList,
                    const Text('Sort by'),
                    ...sortList,
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text("Cancel"),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(
                      context,
                      FilterOptions(
                        category: _selectedCategory,
                        location: _selectedLocation,
                        sort: _selectedSort,
                      ),
                    ),
                    child: Text("Apply"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

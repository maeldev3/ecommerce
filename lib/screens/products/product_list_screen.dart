import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/product_service.dart';
import '../../models/models.dart';
import 'product_card.dart';

class ProductListScreen extends ConsumerStatefulWidget {
  final String? categoryId;
  final String? searchQuery;
  const ProductListScreen({super.key, this.categoryId, this.searchQuery});

  @override
  ConsumerState<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends ConsumerState<ProductListScreen> {
  final _searchController = TextEditingController();
  String? _selectedCategoryId;
  String _sortBy = 'created_at';
  double? _maxPrice;
  bool _inStockOnly = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.categoryId;
    _searchQuery = widget.searchQuery ?? '';
    _searchController.text = _searchQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  ProductFilter get _filter => ProductFilter(
        categoryId: _selectedCategoryId,
        searchQuery: _searchQuery.isEmpty ? null : _searchQuery,
        sortBy: _sortBy,
        maxPrice: _maxPrice,
        inStock: _inStockOnly ? true : null,
      );

  void _showFilterSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => _FilterSheet(
        sortBy: _sortBy,
        maxPrice: _maxPrice,
        inStockOnly: _inStockOnly,
        onApply: (sort, max, stock) {
          setState(() {
            _sortBy = sort;
            _maxPrice = max;
            _inStockOnly = stock;
          });
          Navigator.pop(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider(_filter));
    final categories = ref.watch(categoriesProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Produits'),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            onPressed: _showFilterSheet,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Rechercher...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
              ),
            ),
          ),

          // Category filter chips
          categories.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (cats) => SizedBox(
              height: 40,
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                children: [
                  _FilterChip(
                    label: 'Tous',
                    isSelected: _selectedCategoryId == null,
                    onSelected: () => setState(() => _selectedCategoryId = null),
                  ),
                  ...cats.map((c) => _FilterChip(
                        label: '${c.icon ?? ''} ${c.name}',
                        isSelected: _selectedCategoryId == c.id,
                        onSelected: () => setState(() => _selectedCategoryId = c.id),
                      )),
                ],
              ),
            ),
          ),

          const SizedBox(height: 8),

          // Product Grid
          Expanded(
            child: products.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Erreur: $e')),
              data: (productList) => productList.isEmpty
                  ? const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.search_off, size: 64, color: Colors.grey),
                          SizedBox(height: 16),
                          Text('Aucun produit trouvé', style: TextStyle(color: Colors.grey, fontSize: 16)),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        childAspectRatio: 0.72,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      itemCount: productList.length,
                      itemBuilder: (_, i) => ProductCard(product: productList[i]),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onSelected;

  const _FilterChip({required this.label, required this.isSelected, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onSelected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF6C63FF) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? const Color(0xFF6C63FF) : Colors.grey[300]!),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black87,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _FilterSheet extends StatefulWidget {
  final String sortBy;
  final double? maxPrice;
  final bool inStockOnly;
  final Function(String, double?, bool) onApply;

  const _FilterSheet({
    required this.sortBy,
    this.maxPrice,
    required this.inStockOnly,
    required this.onApply,
  });

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String _sortBy;
  late bool _inStockOnly;
  double _maxPrice = 1000;

  @override
  void initState() {
    super.initState();
    _sortBy = widget.sortBy;
    _inStockOnly = widget.inStockOnly;
    _maxPrice = widget.maxPrice ?? 1000;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Filtres', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 24),
          const Text('Trier par', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              {'label': 'Plus récent', 'value': 'created_at'},
              {'label': 'Prix croissant', 'value': 'price'},
              {'label': 'Popularité', 'value': 'sold_count'},
              {'label': 'Note', 'value': 'rating_avg'},
            ].map((s) => ChoiceChip(
              label: Text(s['label']!),
              selected: _sortBy == s['value'],
              onSelected: (_) => setState(() => _sortBy = s['value']!),
              selectedColor: const Color(0xFF6C63FF),
              labelStyle: TextStyle(color: _sortBy == s['value'] ? Colors.white : Colors.black),
            )).toList(),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Prix max', style: TextStyle(fontWeight: FontWeight.w600)),
              Text('${_maxPrice.round()} €', style: const TextStyle(color: Color(0xFF6C63FF), fontWeight: FontWeight.bold)),
            ],
          ),
          Slider(
            value: _maxPrice,
            min: 0,
            max: 2000,
            divisions: 40,
            activeColor: const Color(0xFF6C63FF),
            onChanged: (v) => setState(() => _maxPrice = v),
          ),
          SwitchListTile(
            title: const Text('En stock uniquement'),
            value: _inStockOnly,
            activeColor: const Color(0xFF6C63FF),
            onChanged: (v) => setState(() => _inStockOnly = v),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => widget.onApply(_sortBy, _maxPrice < 2000 ? _maxPrice : null, _inStockOnly),
              child: const Text('Appliquer'),
            ),
          ),
        ],
      ),
    );
  }
}

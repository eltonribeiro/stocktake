/// ============================================================================
/// EasyStocktake - Tela de Lista de Produtos
/// ============================================================================
/// Esta tela exibe a lista de produtos do inventário atual com
/// opções de filtro e busca. Permite navegar para detalhes do produto.
/// ============================================================================
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/providers.dart';

/// Tela de lista de produtos
class ProductsScreen extends StatefulWidget {
  /// Se true, mostra apenas produtos pendentes
  final bool pendingOnly;

  const ProductsScreen({super.key, this.pendingOnly = false});

  @override
  State<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends State<ProductsScreen> {
  // Controlador de busca
  final _searchController = TextEditingController();

  // Lista de produtos
  List<Product> _products = [];
  List<Product> _filteredProducts = [];

  // Filtros
  String? _selectedLocation;
  List<String> _locations = [];

  // Estado
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProducts() async {
    setState(() => _isLoading = true);

    final inventoryProvider = context.read<InventoryProvider>();
    final countProvider = context.read<CountProvider>();

    if (!inventoryProvider.hasOpenInventory) {
      setState(() => _isLoading = false);
      return;
    }

    final inventoryId = inventoryProvider.currentInventory!.id;

    if (widget.pendingOnly) {
      await countProvider.loadPendingProducts(inventoryId);
      _products = countProvider.pendingProducts;
    } else {
      _products = await countProvider.getAllProducts(inventoryId);
    }

    await countProvider.loadLocations(inventoryId);
    _locations = countProvider.locations;
    _filteredProducts = List.from(_products);

    setState(() => _isLoading = false);
  }

  void _filterProducts() {
    final searchText = _searchController.text.toLowerCase();

    setState(() {
      _filteredProducts =
          _products.where((product) {
            // Filtro por local
            if (_selectedLocation != null &&
                product.location != _selectedLocation) {
              return false;
            }

            // Filtro por busca
            if (searchText.isNotEmpty) {
              return product.sku.toLowerCase().contains(searchText) ||
                  product.ean.toLowerCase().contains(searchText) ||
                  product.description.toLowerCase().contains(searchText);
            }

            return true;
          }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.pendingOnly ? 'Produtos Pendentes' : 'Produtos'),
        actions: [
          // Contador
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                '${_filteredProducts.length} itens',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Barra de filtros
          _buildFilterBar(),

          // Lista de produtos
          Expanded(
            child:
                _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _filteredProducts.isEmpty
                    ? _buildEmptyState()
                    : _buildProductList(),
          ),
        ],
      ),
    );
  }

  /// Barra de filtros
  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Campo de busca
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Buscar por SKU, EAN ou descrição',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(horizontal: 12),
              suffixIcon:
                  _searchController.text.isNotEmpty
                      ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _filterProducts();
                        },
                      )
                      : null,
            ),
            onChanged: (_) => _filterProducts(),
          ),

          const SizedBox(height: 12),

          // Filtro de local
          DropdownButtonFormField<String>(
            initialValue: _selectedLocation,
            decoration: const InputDecoration(
              labelText: 'Filtrar por Local',
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12),
            ),
            items: [
              const DropdownMenuItem(
                value: null,
                child: Text('Todos os locais'),
              ),
              ..._locations.map((location) {
                return DropdownMenuItem(value: location, child: Text(location));
              }),
            ],
            onChanged: (value) {
              _selectedLocation = value;
              _filterProducts();
            },
          ),
        ],
      ),
    );
  }

  /// Estado vazio
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            widget.pendingOnly ? Icons.check_circle : Icons.inventory_2,
            size: 64,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            widget.pendingOnly
                ? 'Todos os produtos foram contados!'
                : 'Nenhum produto encontrado',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            widget.pendingOnly
                ? 'Parabéns! O inventário está completo.'
                : 'Importe produtos para começar.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  /// Lista de produtos
  Widget _buildProductList() {
    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 80),
        itemCount: _filteredProducts.length,
        itemBuilder: (context, index) {
          final product = _filteredProducts[index];
          return _buildProductCard(product);
        },
      ),
    );
  }

  /// Card de produto
  Widget _buildProductCard(Product product) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: () => _showProductDetails(product),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Ícone
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.inventory_2,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
              ),

              const SizedBox(width: 12),

              // Informações
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.description,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        _buildTag('SKU: ${product.sku}', Colors.blue),
                        const SizedBox(width: 8),
                        _buildTag(product.location, Colors.green),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'EAN: ${product.ean} • Qtd: ${product.theoreticalQuantity}',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),

              // Seta
              const Icon(Icons.chevron_right, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }

  /// Tag de informação
  Widget _buildTag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  /// Mostra detalhes do produto
  void _showProductDetails(Product product) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder:
          (context) => DraggableScrollableSheet(
            initialChildSize: 0.6,
            minChildSize: 0.4,
            maxChildSize: 0.9,
            expand: false,
            builder: (context, scrollController) {
              return SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Handle
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Título
                    Text(
                      product.description,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Detalhes
                    _buildDetailRow('SKU', product.sku),
                    _buildDetailRow('EAN', product.ean),
                    _buildDetailRow('Local', product.location),
                    _buildDetailRow(
                      'Quantidade Teórica',
                      product.theoreticalQuantity.toString(),
                    ),

                    const SizedBox(height: 24),

                    // Botão de contar
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          // Navega para tela de contagem com produto selecionado
                          context.read<CountProvider>().selectProduct(product);
                          Navigator.pushNamed(context, '/count');
                        },
                        icon: const Icon(Icons.qr_code_scanner),
                        label: const Text('Realizar Contagem'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
    );
  }

  /// Linha de detalhe
  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

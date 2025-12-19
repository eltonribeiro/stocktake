/// ============================================================================
/// EasyStocktake - Provider de Contagem
/// ============================================================================
/// Este arquivo implementa o provider de contagem usando ChangeNotifier.
/// Gerencia o estado das contagens e expõe métodos para realizar
/// e consultar contagens de produtos.
/// ============================================================================
library;

import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/models.dart';
import '../services/services.dart';

/// Provider para gerenciamento de estado de contagem
class CountProvider extends ChangeNotifier {
  // Serviço de contagem
  final CountService _countService = CountService();

  // Referência ao banco de dados
  final DatabaseHelper _db = DatabaseHelper();

  // Estado de carregamento
  bool _isLoading = false;

  // Mensagem de erro (se houver)
  String? _errorMessage;

  // Mensagem de sucesso (se houver)
  String? _successMessage;

  // Local selecionado para contagem
  String? _selectedLocation;

  // Produto selecionado para contagem
  Product? _selectedProduct;

  // Resumo do produto selecionado
  ProductCountSummary? _productSummary;

  // Lista de locais disponíveis
  List<String> _locations = [];

  // Lista de produtos pendentes
  List<Product> _pendingProducts = [];

  // Lista de produtos com divergência
  List<ProductCountSummary> _divergentProducts = [];

  // Resultado da última validação
  CountValidationResult? _lastValidation;

  /// Verifica se está carregando
  bool get isLoading => _isLoading;

  /// Retorna mensagem de erro (se houver)
  String? get errorMessage => _errorMessage;

  /// Retorna mensagem de sucesso (se houver)
  String? get successMessage => _successMessage;

  /// Retorna o local selecionado
  String? get selectedLocation => _selectedLocation;

  /// Retorna o produto selecionado
  Product? get selectedProduct => _selectedProduct;

  /// Retorna o resumo do produto selecionado
  ProductCountSummary? get productSummary => _productSummary;

  /// Retorna lista de locais disponíveis
  List<String> get locations => _locations;

  /// Retorna lista de produtos pendentes
  List<Product> get pendingProducts => _pendingProducts;

  /// Retorna lista de produtos com divergência
  List<ProductCountSummary> get divergentProducts => _divergentProducts;

  /// Retorna resultado da última validação
  CountValidationResult? get lastValidation => _lastValidation;

  /// Verifica se há um produto selecionado
  bool get hasSelectedProduct => _selectedProduct != null;

  /// Carrega os locais disponíveis do inventário
  Future<void> loadLocations(String inventoryId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _locations = await _countService.getAvailableLocations(inventoryId);
    } catch (e) {
      _errorMessage = 'Erro ao carregar locais: ${e.toString()}';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Seleciona um local para contagem
  void selectLocation(String? location) {
    _selectedLocation = location;
    _selectedProduct = null;
    _productSummary = null;
    _lastValidation = null;
    notifyListeners();
  }

  /// Busca produto por EAN
  Future<bool> findProductByEan(String ean, String inventoryId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final product = await _countService.findProductByEan(ean, inventoryId);

      if (product == null) {
        _errorMessage = 'Produto não encontrado para o EAN: $ean';
        _selectedProduct = null;
        _productSummary = null;
        _isLoading = false;
        notifyListeners();
        return false;
      }

      // Verifica se o local corresponde (se houver local selecionado)
      if (_selectedLocation != null && product.location != _selectedLocation) {
        _errorMessage =
            'Produto encontrado, mas está em outro local.\n'
            'Local esperado: $_selectedLocation\n'
            'Local do produto: ${product.location}';
        _selectedProduct = null;
        _productSummary = null;
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _selectedProduct = product;

      // Carrega resumo de contagens do produto
      if (product.id != null) {
        _productSummary = await _countService.getProductSummary(product.id!);
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Erro ao buscar produto: ${e.toString()}';
      _selectedProduct = null;
      _productSummary = null;
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Seleciona um produto diretamente
  Future<void> selectProduct(Product product) async {
    _selectedProduct = product;
    _selectedLocation = product.location;

    if (product.id != null) {
      _productSummary = await _countService.getProductSummary(product.id!);
    }

    notifyListeners();
  }

  /// Valida se o usuário pode fazer contagem do produto selecionado
  Future<bool> validateCount(User user, String inventoryId) async {
    if (_selectedProduct?.id == null) {
      _errorMessage = 'Nenhum produto selecionado.';
      _lastValidation = null;
      notifyListeners();
      return false;
    }

    try {
      _lastValidation = await _countService.canUserCount(
        productId: _selectedProduct!.id!,
        user: user,
        inventoryId: inventoryId,
      );

      if (!_lastValidation!.canCount) {
        _errorMessage = _lastValidation!.errorMessage;
      } else {
        _errorMessage = null;
      }

      notifyListeners();
      return _lastValidation!.canCount;
    } catch (e) {
      _errorMessage = 'Erro ao validar contagem: ${e.toString()}';
      _lastValidation = null;
      notifyListeners();
      return false;
    }
  }

  /// Registra uma contagem
  Future<CountResult> registerCount({
    required String inventoryId,
    required double countedQuantity,
    required User user,
    String? notes,
  }) async {
    if (_selectedProduct == null) {
      return CountResult.failure('Nenhum produto selecionado.');
    }

    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final result = await _countService.registerCount(
        inventoryId: inventoryId,
        productId: _selectedProduct!.id!,
        sku: _selectedProduct!.sku,
        ean: _selectedProduct!.ean,
        location: _selectedLocation ?? _selectedProduct!.location,
        countedQuantity: countedQuantity,
        user: user,
        notes: notes,
      );

      if (result.success) {
        _successMessage = result.message;
        _productSummary = result.summary;

        // Limpa seleção após contagem bem-sucedida
        // _selectedProduct = null;
        // _lastValidation = null;
      } else {
        _errorMessage = result.errorMessage;
      }

      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _errorMessage = 'Erro ao registrar contagem: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return CountResult.failure(_errorMessage!);
    }
  }

  /// Carrega produtos pendentes de contagem
  Future<void> loadPendingProducts(String inventoryId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _pendingProducts = await _countService.getPendingProducts(inventoryId);
    } catch (e) {
      _errorMessage = 'Erro ao carregar produtos pendentes: ${e.toString()}';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Carrega produtos com divergências
  Future<void> loadDivergentProducts(String inventoryId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _divergentProducts = await _countService.getDivergentProducts(
        inventoryId,
      );
    } catch (e) {
      _errorMessage = 'Erro ao carregar divergências: ${e.toString()}';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Busca todos os produtos de um inventário
  Future<List<Product>> getAllProducts(String inventoryId) async {
    return await _db.getProductsByInventory(inventoryId);
  }

  /// Busca todas as contagens de um inventário
  Future<List<Count>> getInventoryCounts(String inventoryId) async {
    return await _countService.getInventoryCounts(inventoryId);
  }

  /// Busca contagens do usuário atual
  Future<List<Count>> getUserCounts(String userId, String inventoryId) async {
    return await _countService.getUserCounts(userId, inventoryId);
  }

  /// Limpa a seleção atual
  void clearSelection() {
    _selectedProduct = null;
    _productSummary = null;
    _lastValidation = null;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  /// Limpa mensagens
  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  /// Recarrega dados do inventário
  Future<void> refreshData(String inventoryId) async {
    await loadLocations(inventoryId);
    await loadPendingProducts(inventoryId);
    await loadDivergentProducts(inventoryId);
  }
}

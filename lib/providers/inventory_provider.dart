/// ============================================================================
/// EasyStocktake - Provider de Inventário
/// ============================================================================
/// Este arquivo implementa o provider de inventário usando ChangeNotifier.
/// Gerencia o estado do inventário atual e expõe métodos para
/// criar, abrir, fechar e gerenciar inventários.
/// ============================================================================
library;

import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/services.dart';

/// Provider para gerenciamento de estado de inventário
class InventoryProvider extends ChangeNotifier {
  // Serviço de inventário
  final InventoryService _inventoryService = InventoryService();

  // Serviço de importação/exportação
  final ImportExportService _importExportService = ImportExportService();

  // Estado de carregamento
  bool _isLoading = false;

  // Mensagem de erro (se houver)
  String? _errorMessage;

  // Mensagem de sucesso (se houver)
  String? _successMessage;

  // Lista de inventários
  List<Inventory> _inventories = [];

  // Estatísticas do inventário atual
  InventoryStats _stats = InventoryStats.empty();

  // Indica se foi inicializado
  bool _isInitialized = false;

  /// Retorna o inventário atualmente aberto
  Inventory? get currentInventory => _inventoryService.currentInventory;

  /// Verifica se há um inventário aberto
  bool get hasOpenInventory => _inventoryService.hasOpenInventory;

  /// Verifica se está carregando
  bool get isLoading => _isLoading;

  /// Retorna mensagem de erro (se houver)
  String? get errorMessage => _errorMessage;

  /// Retorna mensagem de sucesso (se houver)
  String? get successMessage => _successMessage;

  /// Retorna lista de inventários
  List<Inventory> get inventories => _inventories;

  /// Retorna estatísticas do inventário atual
  InventoryStats get stats => _stats;

  /// Verifica se foi inicializado
  bool get isInitialized => _isInitialized;

  /// Inicializa o provider
  Future<void> initialize() async {
    if (_isInitialized) return;

    _isLoading = true;
    notifyListeners();

    try {
      await _inventoryService.initialize();
      await _loadInventories();
      if (hasOpenInventory) {
        await _loadStats();
      }
      _isInitialized = true;
    } catch (e) {
      _errorMessage = 'Erro ao inicializar: ${e.toString()}';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Carrega lista de inventários
  Future<void> _loadInventories() async {
    _inventories = await _inventoryService.getAllInventories();
  }

  /// Carrega estatísticas do inventário atual
  Future<void> _loadStats() async {
    _stats = await _inventoryService.getCurrentInventoryStats();
  }

  /// Cria um novo inventário
  Future<bool> createInventory({
    required String name,
    required String userId,
    String? notes,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final result = await _inventoryService.createInventory(
        name: name,
        userId: userId,
        notes: notes,
      );

      if (result.success) {
        await _loadInventories();
        _stats = InventoryStats.empty();
        _successMessage = 'Inventário "$name" criado com sucesso!';
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result.errorMessage;
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Erro ao criar inventário: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Fecha o inventário atual
  Future<bool> closeInventory({
    required String userId,
    required bool isSupervisor,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final inventoryName = currentInventory?.name ?? 'Inventário';
      final result = await _inventoryService.closeInventory(
        userId: userId,
        isSupervisor: isSupervisor,
      );

      if (result.success) {
        await _loadInventories();
        _stats = InventoryStats.empty();
        _successMessage = 'Inventário "$inventoryName" fechado com sucesso!';
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result.errorMessage;
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Erro ao fechar inventário: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Reabre um inventário fechado
  Future<bool> reopenInventory({
    required String inventoryId,
    required String userId,
    required bool isSupervisor,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final result = await _inventoryService.reopenInventory(
        inventoryId: inventoryId,
        userId: userId,
        isSupervisor: isSupervisor,
      );

      if (result.success) {
        await _loadInventories();
        await _loadStats();
        _successMessage = 'Inventário reaberto com sucesso!';
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = result.errorMessage;
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Erro ao reabrir inventário: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Importa produtos de arquivo CSV/Excel
  Future<ImportResult> importProducts() async {
    if (!hasOpenInventory) {
      return ImportResult.failure('Não há inventário aberto para importação.');
    }

    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final result = await _importExportService.importProducts(
        currentInventory!.id,
      );

      if (result.success) {
        await _loadStats();
        await _inventoryService.refreshCurrentInventoryStats();
        _successMessage =
            '${result.importedCount} produto(s) importado(s) com sucesso!';
        if (result.errorCount > 0) {
          _successMessage =
              '$_successMessage\n${result.errorCount} linha(s) com erro.';
        }
      } else if (!result.cancelled) {
        _errorMessage = result.errorMessage;
      }

      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _errorMessage = 'Erro ao importar: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return ImportResult.failure(_errorMessage!);
    }
  }

  /// Exporta relatório do inventário
  Future<ExportResult> exportReport(String inventoryId) async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final result = await _importExportService.exportInventoryReport(
        inventoryId,
      );

      if (result.success) {
        // Marca como exportado
        await _inventoryService.markAsExported(inventoryId);
        await _loadInventories();
        _successMessage = 'Relatório exportado: ${result.fileName}';
      } else {
        _errorMessage = result.errorMessage;
      }

      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _errorMessage = 'Erro ao exportar: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return ExportResult.failure(_errorMessage!);
    }
  }

  /// Compartilha arquivo exportado
  Future<void> shareFile(String filePath) async {
    await _importExportService.shareFile(filePath);
  }

  /// Exporta backup do banco de dados
  Future<ExportResult> exportBackup() async {
    _isLoading = true;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      final result = await _importExportService.exportBackup();

      if (result.success) {
        _successMessage = 'Backup criado: ${result.fileName}';
      } else {
        _errorMessage = result.errorMessage;
      }

      _isLoading = false;
      notifyListeners();
      return result;
    } catch (e) {
      _errorMessage = 'Erro ao criar backup: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return ExportResult.failure(_errorMessage!);
    }
  }

  /// Atualiza as estatísticas do inventário atual
  Future<void> refreshStats() async {
    if (!hasOpenInventory) return;

    await _inventoryService.refreshCurrentInventoryStats();
    await _loadStats();
    notifyListeners();
  }

  /// Busca um inventário pelo ID
  Future<Inventory?> getInventoryById(String id) async {
    return await _inventoryService.getInventoryById(id);
  }

  /// Limpa mensagens
  void clearMessages() {
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }
}

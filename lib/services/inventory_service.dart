/// ============================================================================
/// EasyStocktake - Serviço de Inventário
/// ============================================================================
/// Este arquivo implementa o serviço de gerenciamento de inventários.
/// Responsável por criar, abrir, fechar e gerenciar o ciclo de vida
/// dos inventários no sistema.
/// ============================================================================
library;

import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

/// Serviço de gerenciamento de inventários
class InventoryService {
  // Instância singleton
  static final InventoryService _instance = InventoryService._internal();
  factory InventoryService() => _instance;
  InventoryService._internal();

  // Referência ao banco de dados
  final _db = DatabaseHelper();

  // Inventário atualmente aberto (cache)
  Inventory? _currentInventory;

  /// Retorna o inventário atualmente aberto
  Inventory? get currentInventory => _currentInventory;

  /// Verifica se há um inventário aberto
  bool get hasOpenInventory => _currentInventory != null;

  /// Inicializa o serviço e carrega inventário aberto (se existir)
  Future<void> initialize() async {
    _currentInventory = await _db.getOpenInventory();
  }

  /// Cria e abre um novo inventário
  /// [name]: Nome/descrição do inventário
  /// [userId]: ID do usuário que está abrindo
  Future<InventoryResult> createInventory({
    required String name,
    required String userId,
    String? notes,
  }) async {
    try {
      // Verifica se já existe um inventário aberto
      final existingOpen = await _db.getOpenInventory();
      if (existingOpen != null) {
        return InventoryResult.failure(
          'Já existe um inventário aberto. Feche-o antes de criar um novo.',
        );
      }

      // Cria o novo inventário
      final inventory = Inventory(
        id: const Uuid().v4(),
        name: name,
        status: InventoryStatus.open,
        openedByUserId: userId,
        notes: notes,
      );

      await _db.insertInventory(inventory);
      _currentInventory = inventory;

      return InventoryResult.success(inventory);
    } catch (e) {
      return InventoryResult.failure(
        'Erro ao criar inventário: ${e.toString()}',
      );
    }
  }

  /// Fecha o inventário atual
  /// [userId]: ID do usuário que está fechando (deve ser supervisor)
  Future<InventoryResult> closeInventory({
    required String userId,
    required bool isSupervisor,
  }) async {
    try {
      if (_currentInventory == null) {
        return InventoryResult.failure('Não há inventário aberto para fechar.');
      }

      if (!isSupervisor) {
        return InventoryResult.failure(
          'Apenas supervisores podem fechar o inventário.',
        );
      }

      // Verifica se há divergências pendentes
      final divergent = await _db.getDivergentProducts(_currentInventory!.id);
      if (divergent.isNotEmpty) {
        return InventoryResult.failure(
          'Existem ${divergent.length} produto(s) com divergências pendentes. '
          'Resolva as divergências antes de fechar o inventário.',
        );
      }

      // Atualiza o status do inventário
      final closedInventory = _currentInventory!.copyWith(
        status: InventoryStatus.closed,
        closedAt: DateTime.now(),
        closedByUserId: userId,
      );

      await _db.updateInventory(closedInventory);
      _currentInventory = null;

      return InventoryResult.success(closedInventory);
    } catch (e) {
      return InventoryResult.failure(
        'Erro ao fechar inventário: ${e.toString()}',
      );
    }
  }

  /// Reabre um inventário fechado (apenas para correções)
  Future<InventoryResult> reopenInventory({
    required String inventoryId,
    required String userId,
    required bool isSupervisor,
  }) async {
    try {
      if (!isSupervisor) {
        return InventoryResult.failure(
          'Apenas supervisores podem reabrir inventários.',
        );
      }

      // Verifica se já há outro inventário aberto
      final existingOpen = await _db.getOpenInventory();
      if (existingOpen != null) {
        return InventoryResult.failure(
          'Já existe um inventário aberto. Feche-o antes de reabrir outro.',
        );
      }

      final inventory = await _db.getInventoryById(inventoryId);
      if (inventory == null) {
        return InventoryResult.failure('Inventário não encontrado.');
      }

      if (inventory.isExported) {
        return InventoryResult.failure(
          'Inventários exportados não podem ser reabertos.',
        );
      }

      // Reabre o inventário
      final reopenedInventory = inventory.copyWith(
        status: InventoryStatus.open,
        closedAt: null,
        closedByUserId: null,
      );

      await _db.updateInventory(reopenedInventory);
      _currentInventory = reopenedInventory;

      return InventoryResult.success(reopenedInventory);
    } catch (e) {
      return InventoryResult.failure(
        'Erro ao reabrir inventário: ${e.toString()}',
      );
    }
  }

  /// Marca um inventário como exportado
  Future<InventoryResult> markAsExported(String inventoryId) async {
    try {
      final inventory = await _db.getInventoryById(inventoryId);
      if (inventory == null) {
        return InventoryResult.failure('Inventário não encontrado.');
      }

      if (!inventory.isClosed) {
        return InventoryResult.failure(
          'O inventário precisa estar fechado para ser exportado.',
        );
      }

      final exportedInventory = inventory.copyWith(
        status: InventoryStatus.exported,
      );

      await _db.updateInventory(exportedInventory);

      return InventoryResult.success(exportedInventory);
    } catch (e) {
      return InventoryResult.failure(
        'Erro ao marcar como exportado: ${e.toString()}',
      );
    }
  }

  /// Lista todos os inventários
  Future<List<Inventory>> getAllInventories() async {
    return await _db.getAllInventories();
  }

  /// Busca um inventário pelo ID
  Future<Inventory?> getInventoryById(String id) async {
    return await _db.getInventoryById(id);
  }

  /// Atualiza as estatísticas do inventário atual
  Future<void> refreshCurrentInventoryStats() async {
    if (_currentInventory == null) return;

    await _db.updateInventoryStats(_currentInventory!.id);
    _currentInventory = await _db.getInventoryById(_currentInventory!.id);
  }

  /// Retorna estatísticas do inventário atual
  Future<InventoryStats> getCurrentInventoryStats() async {
    if (_currentInventory == null) {
      return InventoryStats.empty();
    }

    final inventoryId = _currentInventory!.id;
    final products = await _db.getProductsByInventory(inventoryId);
    final pending = await _db.getPendingProducts(inventoryId);
    final divergent = await _db.getDivergentProducts(inventoryId);

    return InventoryStats(
      totalProducts: products.length,
      countedProducts: products.length - pending.length,
      pendingProducts: pending.length,
      divergentProducts: divergent.length,
      completedProducts: products.length - pending.length - divergent.length,
    );
  }
}

/// Resultado de operação de inventário
class InventoryResult {
  final bool success;
  final Inventory? inventory;
  final String? errorMessage;

  InventoryResult._({required this.success, this.inventory, this.errorMessage});

  factory InventoryResult.success(Inventory inventory) {
    return InventoryResult._(success: true, inventory: inventory);
  }

  factory InventoryResult.failure(String message) {
    return InventoryResult._(success: false, errorMessage: message);
  }
}

/// Estatísticas do inventário
class InventoryStats {
  final int totalProducts;
  final int countedProducts;
  final int pendingProducts;
  final int divergentProducts;
  final int completedProducts;

  InventoryStats({
    required this.totalProducts,
    required this.countedProducts,
    required this.pendingProducts,
    required this.divergentProducts,
    required this.completedProducts,
  });

  factory InventoryStats.empty() {
    return InventoryStats(
      totalProducts: 0,
      countedProducts: 0,
      pendingProducts: 0,
      divergentProducts: 0,
      completedProducts: 0,
    );
  }

  /// Percentual de progresso geral
  double get progressPercentage {
    if (totalProducts == 0) return 0.0;
    return (countedProducts / totalProducts) * 100;
  }

  /// Percentual de produtos completos (sem divergência)
  double get completionPercentage {
    if (totalProducts == 0) return 0.0;
    return (completedProducts / totalProducts) * 100;
  }

  /// Percentual de divergências
  double get divergencePercentage {
    if (countedProducts == 0) return 0.0;
    return (divergentProducts / countedProducts) * 100;
  }
}

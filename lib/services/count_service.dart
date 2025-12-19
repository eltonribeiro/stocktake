/// ============================================================================
/// EasyStocktake - Serviço de Contagem
/// ============================================================================
/// Este arquivo implementa o serviço de contagem de produtos.
/// Gerencia o fluxo de contagem, validação de operadores e
/// tratamento de divergências (1ª, 2ª e 3ª contagens).
/// ============================================================================
library;

import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

/// Serviço de gerenciamento de contagens
class CountService {
  // Instância singleton
  static final CountService _instance = CountService._internal();
  factory CountService() => _instance;
  CountService._internal();

  // Referência ao banco de dados
  final _db = DatabaseHelper();

  /// Busca um produto pelo EAN em um inventário
  Future<Product?> findProductByEan(String ean, String inventoryId) async {
    final products = await _db.getProductsByEan(ean, inventoryId);
    return products.isNotEmpty ? products.first : null;
  }

  /// Busca produtos por local em um inventário
  Future<List<Product>> findProductsByLocation(
    String location,
    String inventoryId,
  ) async {
    return await _db.getProductsByLocation(location, inventoryId);
  }

  /// Verifica se um usuário pode fazer contagem de um produto
  /// Retorna null se pode contar, ou uma mensagem de erro se não pode
  Future<CountValidationResult> canUserCount({
    required int productId,
    required User user,
    required String inventoryId,
  }) async {
    // Busca o resumo de contagens do produto
    final summary = await _db.getProductCountSummary(productId);
    if (summary == null) {
      return CountValidationResult.failure('Produto não encontrado.');
    }

    // Determina qual contagem é necessária
    final nextCount = summary.nextCountNumber;

    if (nextCount == null) {
      return CountValidationResult.failure(
        'Este produto já teve todas as contagens necessárias.',
      );
    }

    // Valida se o usuário pode fazer esta contagem
    switch (nextCount) {
      case CountNumber.first:
        // Qualquer operador pode fazer a primeira contagem
        return CountValidationResult.success(
          countNumber: CountNumber.first,
          message: 'Primeira contagem',
        );

      case CountNumber.second:
        // Segunda contagem deve ser feita por operador diferente
        if (summary.firstCount?.userId == user.id) {
          return CountValidationResult.failure(
            'A segunda contagem deve ser feita por um operador diferente. '
            'O operador ${summary.firstCount?.userName} já realizou a primeira contagem.',
          );
        }
        return CountValidationResult.success(
          countNumber: CountNumber.second,
          message: 'Segunda contagem (divergência detectada)',
        );

      case CountNumber.third:
        // Terceira contagem deve ser feita por um supervisor
        if (!user.isSupervisor) {
          return CountValidationResult.failure(
            'A terceira contagem deve ser feita por um supervisor.',
          );
        }
        // Verifica se o supervisor não fez as contagens anteriores
        if (summary.firstCount?.userId == user.id ||
            summary.secondCount?.userId == user.id) {
          return CountValidationResult.failure(
            'O supervisor não pode fazer a terceira contagem se já participou das contagens anteriores.',
          );
        }
        return CountValidationResult.success(
          countNumber: CountNumber.third,
          message:
              'Terceira contagem (resolução de divergência pelo supervisor)',
        );
    }
  }

  /// Registra uma nova contagem
  Future<CountResult> registerCount({
    required String inventoryId,
    required int productId,
    required String sku,
    required String ean,
    required String location,
    required double countedQuantity,
    required User user,
    String? notes,
  }) async {
    try {
      // Valida se o usuário pode fazer a contagem
      final validation = await canUserCount(
        productId: productId,
        user: user,
        inventoryId: inventoryId,
      );

      if (!validation.canCount) {
        return CountResult.failure(validation.errorMessage!);
      }

      // Cria a contagem
      final count = Count(
        id: const Uuid().v4(),
        inventoryId: inventoryId,
        productId: productId,
        sku: sku,
        ean: ean,
        location: location,
        countedQuantity: countedQuantity,
        countNumber: validation.countNumber!,
        userId: user.id,
        userName: user.name,
        notes: notes,
      );

      // Salva no banco
      await _db.insertCount(count);

      // Atualiza estatísticas do inventário
      await _db.updateInventoryStats(inventoryId);

      // Busca o resumo atualizado
      final summary = await _db.getProductCountSummary(productId);

      return CountResult.success(
        count: count,
        summary: summary,
        message: _getCountResultMessage(count, summary),
      );
    } catch (e) {
      return CountResult.failure('Erro ao registrar contagem: ${e.toString()}');
    }
  }

  /// Busca o resumo de contagens de um produto
  Future<ProductCountSummary?> getProductSummary(int productId) async {
    return await _db.getProductCountSummary(productId);
  }

  /// Lista produtos pendentes de contagem
  Future<List<Product>> getPendingProducts(String inventoryId) async {
    return await _db.getPendingProducts(inventoryId);
  }

  /// Lista produtos com divergências pendentes
  Future<List<ProductCountSummary>> getDivergentProducts(
    String inventoryId,
  ) async {
    return await _db.getDivergentProducts(inventoryId);
  }

  /// Lista todas as contagens de um inventário
  Future<List<Count>> getInventoryCounts(String inventoryId) async {
    return await _db.getCountsByInventory(inventoryId);
  }

  /// Lista todas as contagens de um usuário em um inventário
  Future<List<Count>> getUserCounts(String userId, String inventoryId) async {
    final allCounts = await _db.getCountsByInventory(inventoryId);
    return allCounts.where((c) => c.userId == userId).toList();
  }

  /// Lista locais únicos do inventário para seleção
  Future<List<String>> getAvailableLocations(String inventoryId) async {
    return await _db.getUniqueLocations(inventoryId);
  }

  /// Gera mensagem de resultado da contagem
  String _getCountResultMessage(Count count, ProductCountSummary? summary) {
    if (summary == null) return 'Contagem registrada.';

    final buffer = StringBuffer();
    buffer.writeln('${count.countNumber.displayName} registrada.');
    buffer.writeln('Quantidade contada: ${count.countedQuantity}');
    buffer.writeln('Quantidade teórica: ${summary.theoreticalQuantity}');

    if (summary.isComplete) {
      if (summary.hasDivergence) {
        buffer.writeln(
          '⚠️ Divergência confirmada: ${summary.finalQuantity} (contado) x ${summary.theoreticalQuantity} (teórico)',
        );
      } else {
        buffer.writeln('✅ Contagem finalizada sem divergência.');
      }
    } else {
      if (summary.needsSecondCount) {
        buffer.writeln('⏳ Necessária 2ª contagem por outro operador.');
      } else if (summary.needsThirdCount) {
        buffer.writeln('⏳ Necessária 3ª contagem por supervisor.');
      }
    }

    return buffer.toString();
  }
}

/// Resultado da validação de contagem
class CountValidationResult {
  final bool canCount;
  final CountNumber? countNumber;
  final String? message;
  final String? errorMessage;

  CountValidationResult._({
    required this.canCount,
    this.countNumber,
    this.message,
    this.errorMessage,
  });

  factory CountValidationResult.success({
    required CountNumber countNumber,
    required String message,
  }) {
    return CountValidationResult._(
      canCount: true,
      countNumber: countNumber,
      message: message,
    );
  }

  factory CountValidationResult.failure(String error) {
    return CountValidationResult._(canCount: false, errorMessage: error);
  }
}

/// Resultado da operação de contagem
class CountResult {
  final bool success;
  final Count? count;
  final ProductCountSummary? summary;
  final String? message;
  final String? errorMessage;

  CountResult._({
    required this.success,
    this.count,
    this.summary,
    this.message,
    this.errorMessage,
  });

  factory CountResult.success({
    required Count count,
    ProductCountSummary? summary,
    String? message,
  }) {
    return CountResult._(
      success: true,
      count: count,
      summary: summary,
      message: message,
    );
  }

  factory CountResult.failure(String error) {
    return CountResult._(success: false, errorMessage: error);
  }
}

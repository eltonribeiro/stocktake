/// ============================================================================
/// EasyStocktake - Modelo de Contagem
/// ============================================================================
/// Este arquivo define a classe Count que representa uma contagem individual
/// de um produto. O sistema suporta até 3 contagens por produto:
/// - 1ª contagem: realizada por qualquer operador
/// - 2ª contagem: realizada por operador diferente (em caso de divergência)
/// - 3ª contagem: realizada por supervisor (em caso de divergência persistente)
/// ============================================================================
library;

/// Enumeração dos números de contagem possíveis
enum CountNumber {
  /// Primeira contagem
  first,

  /// Segunda contagem (divergência)
  second,

  /// Terceira contagem (supervisor)
  third,
}

/// Extensão para converter CountNumber para/de int
extension CountNumberExtension on CountNumber {
  /// Converte o enum para int para armazenamento no banco
  int get value {
    switch (this) {
      case CountNumber.first:
        return 1;
      case CountNumber.second:
        return 2;
      case CountNumber.third:
        return 3;
    }
  }

  /// Retorna o nome de exibição do número da contagem
  String get displayName {
    switch (this) {
      case CountNumber.first:
        return '1ª Contagem';
      case CountNumber.second:
        return '2ª Contagem';
      case CountNumber.third:
        return '3ª Contagem';
    }
  }

  /// Cria um CountNumber a partir de um int
  static CountNumber fromInt(int value) {
    switch (value) {
      case 2:
        return CountNumber.second;
      case 3:
        return CountNumber.third;
      case 1:
      default:
        return CountNumber.first;
    }
  }
}

/// Classe que representa uma contagem de produto
class Count {
  /// Identificador único da contagem (UUID)
  final String id;

  /// ID do inventário ao qual esta contagem pertence
  final String inventoryId;

  /// ID do produto contado
  final int productId;

  /// SKU do produto (para referência rápida)
  final String sku;

  /// EAN do produto (código de barras escaneado)
  final String ean;

  /// Local onde a contagem foi realizada
  final String location;

  /// Quantidade contada
  final double countedQuantity;

  /// Número da contagem (1ª, 2ª ou 3ª)
  final CountNumber countNumber;

  /// ID do usuário que realizou a contagem
  final String userId;

  /// Nome do usuário que realizou a contagem (para exibição)
  final String userName;

  /// Data e hora da contagem
  final DateTime countedAt;

  /// Observações sobre a contagem
  final String? notes;

  /// Construtor da classe Count
  Count({
    required this.id,
    required this.inventoryId,
    required this.productId,
    required this.sku,
    required this.ean,
    required this.location,
    required this.countedQuantity,
    required this.countNumber,
    required this.userId,
    required this.userName,
    DateTime? countedAt,
    this.notes,
  }) : countedAt = countedAt ?? DateTime.now();

  /// Cria uma instância de Count a partir de um Map (usado ao ler do banco)
  factory Count.fromMap(Map<String, dynamic> map) {
    return Count(
      id: map['id'] as String,
      inventoryId: map['inventory_id'] as String,
      productId: map['product_id'] as int,
      sku: map['sku'] as String,
      ean: map['ean'] as String,
      location: map['location'] as String,
      countedQuantity: (map['counted_quantity'] as num).toDouble(),
      countNumber: CountNumberExtension.fromInt(map['count_number'] as int),
      userId: map['user_id'] as String,
      userName: map['user_name'] as String,
      countedAt: DateTime.parse(map['counted_at'] as String),
      notes: map['notes'] as String?,
    );
  }

  /// Converte a instância para um Map (usado ao salvar no banco)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'inventory_id': inventoryId,
      'product_id': productId,
      'sku': sku,
      'ean': ean,
      'location': location,
      'counted_quantity': countedQuantity,
      'count_number': countNumber.value,
      'user_id': userId,
      'user_name': userName,
      'counted_at': countedAt.toIso8601String(),
      'notes': notes,
    };
  }

  /// Cria uma cópia da contagem com alguns campos alterados
  Count copyWith({
    String? id,
    String? inventoryId,
    int? productId,
    String? sku,
    String? ean,
    String? location,
    double? countedQuantity,
    CountNumber? countNumber,
    String? userId,
    String? userName,
    DateTime? countedAt,
    String? notes,
  }) {
    return Count(
      id: id ?? this.id,
      inventoryId: inventoryId ?? this.inventoryId,
      productId: productId ?? this.productId,
      sku: sku ?? this.sku,
      ean: ean ?? this.ean,
      location: location ?? this.location,
      countedQuantity: countedQuantity ?? this.countedQuantity,
      countNumber: countNumber ?? this.countNumber,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      countedAt: countedAt ?? this.countedAt,
      notes: notes ?? this.notes,
    );
  }

  /// Verifica se é a primeira contagem
  bool get isFirstCount => countNumber == CountNumber.first;

  /// Verifica se é a segunda contagem
  bool get isSecondCount => countNumber == CountNumber.second;

  /// Verifica se é a terceira contagem
  bool get isThirdCount => countNumber == CountNumber.third;

  @override
  String toString() {
    return 'Count(id: $id, sku: $sku, quantity: $countedQuantity, countNumber: ${countNumber.displayName})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Count && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Classe que agrupa todas as contagens de um produto para análise de divergências
class ProductCountSummary {
  /// Produto relacionado
  final int productId;

  /// SKU do produto
  final String sku;

  /// EAN do produto
  final String ean;

  /// Descrição do produto
  final String description;

  /// Local do produto
  final String location;

  /// Quantidade teórica
  final double theoreticalQuantity;

  /// Lista de contagens realizadas
  final List<Count> counts;

  ProductCountSummary({
    required this.productId,
    required this.sku,
    required this.ean,
    required this.description,
    required this.location,
    required this.theoreticalQuantity,
    required this.counts,
  });

  /// Primeira contagem (se existir)
  Count? get firstCount {
    try {
      return counts.firstWhere((c) => c.countNumber == CountNumber.first);
    } catch (_) {
      return null;
    }
  }

  /// Segunda contagem (se existir)
  Count? get secondCount {
    try {
      return counts.firstWhere((c) => c.countNumber == CountNumber.second);
    } catch (_) {
      return null;
    }
  }

  /// Terceira contagem (se existir)
  Count? get thirdCount {
    try {
      return counts.firstWhere((c) => c.countNumber == CountNumber.third);
    } catch (_) {
      return null;
    }
  }

  /// Verifica se há divergência com a quantidade teórica
  bool get hasDivergence {
    final finalQty = finalQuantity;
    if (finalQty == null) return false;
    return finalQty != theoreticalQuantity;
  }

  /// Verifica se precisa de segunda contagem
  bool get needsSecondCount {
    if (firstCount == null) return false;
    if (secondCount != null) return false;
    return firstCount!.countedQuantity != theoreticalQuantity;
  }

  /// Verifica se precisa de terceira contagem
  bool get needsThirdCount {
    if (firstCount == null || secondCount == null) return false;
    if (thirdCount != null) return false;
    // Precisa de terceira se primeira e segunda são diferentes
    return firstCount!.countedQuantity != secondCount!.countedQuantity;
  }

  /// Número da próxima contagem necessária (null se completo)
  CountNumber? get nextCountNumber {
    if (firstCount == null) return CountNumber.first;
    if (needsSecondCount) return CountNumber.second;
    if (needsThirdCount) return CountNumber.third;
    return null;
  }

  /// Calcula a quantidade final válida
  /// - Se apenas 1ª contagem e igual ao teórico: usa 1ª contagem
  /// - Se 1ª e 2ª contagens são iguais: usa valor coincidente
  /// - Se há 3ª contagem: usa 3ª contagem
  double? get finalQuantity {
    // Se tem terceira contagem, ela é a definitiva
    if (thirdCount != null) {
      return thirdCount!.countedQuantity;
    }

    // Se tem primeira e segunda contagem
    if (firstCount != null && secondCount != null) {
      // Se são iguais, usa o valor coincidente
      if (firstCount!.countedQuantity == secondCount!.countedQuantity) {
        return firstCount!.countedQuantity;
      }
      // Se são diferentes, precisa de terceira contagem
      return null;
    }

    // Se só tem primeira contagem
    if (firstCount != null) {
      // Se igual ao teórico, está ok
      if (firstCount!.countedQuantity == theoreticalQuantity) {
        return firstCount!.countedQuantity;
      }
      // Se diferente, precisa de segunda contagem
      return null;
    }

    return null;
  }

  /// Verifica se a contagem está completa (tem quantidade final válida)
  bool get isComplete => finalQuantity != null;

  /// Status de contagem para exibição
  String get statusText {
    if (counts.isEmpty) return 'Pendente';
    if (isComplete) {
      return hasDivergence ? 'Completo (Divergente)' : 'Completo';
    }
    if (needsSecondCount) return 'Aguardando 2ª Contagem';
    if (needsThirdCount) return 'Aguardando 3ª Contagem';
    return 'Em andamento';
  }
}

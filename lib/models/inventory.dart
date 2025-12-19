/// ============================================================================
/// EasyStocktake - Modelo de Inventário
/// ============================================================================
/// Este arquivo define a classe Inventory que representa um período de
/// inventário. O inventário controla o ciclo de contagem de estoque,
/// desde a abertura até o fechamento e exportação dos resultados.
/// ============================================================================
library;

/// Enumeração dos status possíveis de um inventário
enum InventoryStatus {
  /// Inventário aberto - contagens em andamento
  open,

  /// Inventário fechado - contagens finalizadas, pronto para exportação
  closed,

  /// Inventário exportado - relatório já foi gerado
  exported,
}

/// Extensão para converter InventoryStatus para/de String
extension InventoryStatusExtension on InventoryStatus {
  /// Converte o enum para String para armazenamento no banco
  String get value {
    switch (this) {
      case InventoryStatus.open:
        return 'open';
      case InventoryStatus.closed:
        return 'closed';
      case InventoryStatus.exported:
        return 'exported';
    }
  }

  /// Retorna o nome de exibição do status
  String get displayName {
    switch (this) {
      case InventoryStatus.open:
        return 'Aberto';
      case InventoryStatus.closed:
        return 'Fechado';
      case InventoryStatus.exported:
        return 'Exportado';
    }
  }

  /// Cria um InventoryStatus a partir de uma String
  static InventoryStatus fromString(String value) {
    switch (value.toLowerCase()) {
      case 'closed':
        return InventoryStatus.closed;
      case 'exported':
        return InventoryStatus.exported;
      case 'open':
      default:
        return InventoryStatus.open;
    }
  }
}

/// Classe que representa um inventário no sistema
class Inventory {
  /// Identificador único do inventário (UUID)
  final String id;

  /// Nome/descrição do inventário
  final String name;

  /// Status atual do inventário
  final InventoryStatus status;

  /// Data e hora de abertura do inventário
  final DateTime openedAt;

  /// Data e hora de fechamento do inventário (null se ainda aberto)
  final DateTime? closedAt;

  /// ID do usuário que abriu o inventário
  final String openedByUserId;

  /// ID do usuário que fechou o inventário (null se ainda aberto)
  final String? closedByUserId;

  /// Total de produtos carregados no inventário
  final int totalProducts;

  /// Total de produtos já contados
  final int countedProducts;

  /// Total de divergências encontradas
  final int divergences;

  /// Observações adicionais sobre o inventário
  final String? notes;

  /// Construtor da classe Inventory
  Inventory({
    required this.id,
    required this.name,
    this.status = InventoryStatus.open,
    DateTime? openedAt,
    this.closedAt,
    required this.openedByUserId,
    this.closedByUserId,
    this.totalProducts = 0,
    this.countedProducts = 0,
    this.divergences = 0,
    this.notes,
  }) : openedAt = openedAt ?? DateTime.now();

  /// Cria uma instância de Inventory a partir de um Map (usado ao ler do banco)
  factory Inventory.fromMap(Map<String, dynamic> map) {
    return Inventory(
      id: map['id'] as String,
      name: map['name'] as String,
      status: InventoryStatusExtension.fromString(map['status'] as String),
      openedAt: DateTime.parse(map['opened_at'] as String),
      closedAt:
          map['closed_at'] != null
              ? DateTime.parse(map['closed_at'] as String)
              : null,
      openedByUserId: map['opened_by_user_id'] as String,
      closedByUserId: map['closed_by_user_id'] as String?,
      totalProducts: map['total_products'] as int? ?? 0,
      countedProducts: map['counted_products'] as int? ?? 0,
      divergences: map['divergences'] as int? ?? 0,
      notes: map['notes'] as String?,
    );
  }

  /// Converte a instância para um Map (usado ao salvar no banco)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'status': status.value,
      'opened_at': openedAt.toIso8601String(),
      'closed_at': closedAt?.toIso8601String(),
      'opened_by_user_id': openedByUserId,
      'closed_by_user_id': closedByUserId,
      'total_products': totalProducts,
      'counted_products': countedProducts,
      'divergences': divergences,
      'notes': notes,
    };
  }

  /// Cria uma cópia do inventário com alguns campos alterados
  Inventory copyWith({
    String? id,
    String? name,
    InventoryStatus? status,
    DateTime? openedAt,
    DateTime? closedAt,
    String? openedByUserId,
    String? closedByUserId,
    int? totalProducts,
    int? countedProducts,
    int? divergences,
    String? notes,
  }) {
    return Inventory(
      id: id ?? this.id,
      name: name ?? this.name,
      status: status ?? this.status,
      openedAt: openedAt ?? this.openedAt,
      closedAt: closedAt ?? this.closedAt,
      openedByUserId: openedByUserId ?? this.openedByUserId,
      closedByUserId: closedByUserId ?? this.closedByUserId,
      totalProducts: totalProducts ?? this.totalProducts,
      countedProducts: countedProducts ?? this.countedProducts,
      divergences: divergences ?? this.divergences,
      notes: notes ?? this.notes,
    );
  }

  /// Verifica se o inventário está aberto para contagens
  bool get isOpen => status == InventoryStatus.open;

  /// Verifica se o inventário está fechado
  bool get isClosed => status == InventoryStatus.closed;

  /// Verifica se o inventário já foi exportado
  bool get isExported => status == InventoryStatus.exported;

  /// Calcula o percentual de produtos contados
  double get progressPercentage {
    if (totalProducts == 0) return 0.0;
    return (countedProducts / totalProducts) * 100;
  }

  /// Calcula o percentual de divergências
  double get divergencePercentage {
    if (countedProducts == 0) return 0.0;
    return (divergences / countedProducts) * 100;
  }

  @override
  String toString() {
    return 'Inventory(id: $id, name: $name, status: ${status.displayName})';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Inventory && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// ============================================================================
/// EasyStocktake - Modelo de Produto
/// ============================================================================
/// Este arquivo define a classe Product que representa um item do estoque.
/// Os produtos são carregados via importação de arquivo CSV/Excel e contêm
/// as informações necessárias para o inventário.
/// ============================================================================
library;

/// Classe que representa um produto no sistema de inventário
class Product {
  /// Identificador único do produto no banco local (auto-incremento)
  final int? id;

  /// SKU - Código interno do produto (Stock Keeping Unit)
  final String sku;

  /// EAN - Código de barras do produto (European Article Number)
  final String ean;

  /// Descrição do produto
  final String description;

  /// Local/Endereçamento do produto no estoque
  final String location;

  /// Quantidade teórica (estoque atual conforme sistema)
  final double theoreticalQuantity;

  /// ID do inventário ao qual este produto pertence
  final String inventoryId;

  /// Data de importação do produto
  final DateTime importedAt;

  /// Construtor da classe Product
  Product({
    this.id,
    required this.sku,
    required this.ean,
    required this.description,
    required this.location,
    required this.theoreticalQuantity,
    required this.inventoryId,
    DateTime? importedAt,
  }) : importedAt = importedAt ?? DateTime.now();

  /// Cria uma instância de Product a partir de um Map (usado ao ler do banco)
  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      id: map['id'] as int?,
      sku: map['sku'] as String,
      ean: map['ean'] as String,
      description: map['description'] as String,
      location: map['location'] as String,
      theoreticalQuantity: (map['theoretical_quantity'] as num).toDouble(),
      inventoryId: map['inventory_id'] as String,
      importedAt: DateTime.parse(map['imported_at'] as String),
    );
  }

  /// Converte a instância para um Map (usado ao salvar no banco)
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'sku': sku,
      'ean': ean,
      'description': description,
      'location': location,
      'theoretical_quantity': theoreticalQuantity,
      'inventory_id': inventoryId,
      'imported_at': importedAt.toIso8601String(),
    };
  }

  /// Cria uma instância de Product a partir de uma linha de CSV
  /// Ordem esperada: SKU, EAN, Descrição, Local, Quantidade Teórica
  factory Product.fromCsvRow(List<dynamic> row, String inventoryId) {
    return Product(
      sku: row[0]?.toString().trim() ?? '',
      ean: row[1]?.toString().trim() ?? '',
      description: row[2]?.toString().trim() ?? '',
      location: row[3]?.toString().trim() ?? '',
      theoreticalQuantity: double.tryParse(row[4]?.toString() ?? '0') ?? 0.0,
      inventoryId: inventoryId,
    );
  }

  /// Cria uma cópia do produto com alguns campos alterados
  Product copyWith({
    int? id,
    String? sku,
    String? ean,
    String? description,
    String? location,
    double? theoreticalQuantity,
    String? inventoryId,
    DateTime? importedAt,
  }) {
    return Product(
      id: id ?? this.id,
      sku: sku ?? this.sku,
      ean: ean ?? this.ean,
      description: description ?? this.description,
      location: location ?? this.location,
      theoreticalQuantity: theoreticalQuantity ?? this.theoreticalQuantity,
      inventoryId: inventoryId ?? this.inventoryId,
      importedAt: importedAt ?? this.importedAt,
    );
  }

  /// Valida se o produto possui os campos obrigatórios preenchidos
  bool get isValid {
    return sku.isNotEmpty && ean.isNotEmpty && description.isNotEmpty;
  }

  @override
  String toString() {
    return 'Product(sku: $sku, ean: $ean, description: $description, location: $location)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Product &&
        other.sku == sku &&
        other.inventoryId == inventoryId;
  }

  @override
  int get hashCode => sku.hashCode ^ inventoryId.hashCode;
}

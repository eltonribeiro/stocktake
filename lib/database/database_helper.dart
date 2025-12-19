/// ============================================================================
/// EasyStocktake - Database Helper
/// ============================================================================
/// Este arquivo implementa o gerenciador de banco de dados SQLite.
/// Responsável por criar as tabelas, executar migrações e fornecer
/// acesso ao banco de dados para todos os serviços do aplicativo.
/// ============================================================================
library;

import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

/// Classe singleton para gerenciamento do banco de dados SQLite
class DatabaseHelper {
  // Instância singleton
  static final DatabaseHelper _instance = DatabaseHelper._internal();

  // Fábrica que retorna a instância singleton
  factory DatabaseHelper() => _instance;

  // Construtor privado
  DatabaseHelper._internal();

  // Instância do banco de dados
  static Database? _database;

  // Nome do banco de dados
  static const String _databaseName = 'easy_stocktake.db';

  // Versão do banco de dados (incrementar para migrações)
  static const int _databaseVersion = 1;

  /// Obtém a instância do banco de dados (cria se não existir)
  Future<Database> get database async {
    _database ??= await _initDatabase();
    return _database!;
  }

  /// Inicializa o banco de dados
  Future<Database> _initDatabase() async {
    final databasesPath = await getDatabasesPath();
    final path = join(databasesPath, _databaseName);

    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  /// Cria as tabelas do banco de dados
  Future<void> _onCreate(Database db, int version) async {
    // Tabela de usuários
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        role TEXT NOT NULL DEFAULT 'operator',
        access_token TEXT,
        created_at TEXT NOT NULL,
        is_active INTEGER NOT NULL DEFAULT 1
      )
    ''');

    // Tabela de inventários
    await db.execute('''
      CREATE TABLE inventories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'open',
        opened_at TEXT NOT NULL,
        closed_at TEXT,
        opened_by_user_id TEXT NOT NULL,
        closed_by_user_id TEXT,
        total_products INTEGER DEFAULT 0,
        counted_products INTEGER DEFAULT 0,
        divergences INTEGER DEFAULT 0,
        notes TEXT,
        FOREIGN KEY (opened_by_user_id) REFERENCES users(id),
        FOREIGN KEY (closed_by_user_id) REFERENCES users(id)
      )
    ''');

    // Tabela de produtos
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sku TEXT NOT NULL,
        ean TEXT NOT NULL,
        description TEXT NOT NULL,
        location TEXT NOT NULL,
        theoretical_quantity REAL NOT NULL DEFAULT 0,
        inventory_id TEXT NOT NULL,
        imported_at TEXT NOT NULL,
        FOREIGN KEY (inventory_id) REFERENCES inventories(id),
        UNIQUE(sku, inventory_id)
      )
    ''');

    // Tabela de contagens
    await db.execute('''
      CREATE TABLE counts (
        id TEXT PRIMARY KEY,
        inventory_id TEXT NOT NULL,
        product_id INTEGER NOT NULL,
        sku TEXT NOT NULL,
        ean TEXT NOT NULL,
        location TEXT NOT NULL,
        counted_quantity REAL NOT NULL,
        count_number INTEGER NOT NULL,
        user_id TEXT NOT NULL,
        user_name TEXT NOT NULL,
        counted_at TEXT NOT NULL,
        notes TEXT,
        FOREIGN KEY (inventory_id) REFERENCES inventories(id),
        FOREIGN KEY (product_id) REFERENCES products(id),
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');

    // Índices para otimização de consultas
    await db.execute(
      'CREATE INDEX idx_products_inventory ON products(inventory_id)',
    );
    await db.execute('CREATE INDEX idx_products_ean ON products(ean)');
    await db.execute(
      'CREATE INDEX idx_products_location ON products(location)',
    );
    await db.execute(
      'CREATE INDEX idx_counts_inventory ON counts(inventory_id)',
    );
    await db.execute('CREATE INDEX idx_counts_product ON counts(product_id)');
    await db.execute('CREATE INDEX idx_counts_user ON counts(user_id)');
  }

  /// Executa migrações quando a versão do banco é atualizada
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Adicionar migrações futuras aqui
    // Exemplo:
    // if (oldVersion < 2) {
    //   await db.execute('ALTER TABLE users ADD COLUMN phone TEXT');
    // }
  }

  // ============================================================================
  // OPERAÇÕES DE USUÁRIO
  // ============================================================================

  /// Insere um novo usuário no banco
  Future<void> insertUser(User user) async {
    final db = await database;
    await db.insert(
      'users',
      user.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Busca um usuário pelo ID
  Future<User?> getUserById(String id) async {
    final db = await database;
    final maps = await db.query('users', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return User.fromMap(maps.first);
  }

  /// Busca um usuário pelo email
  Future<User?> getUserByEmail(String email) async {
    final db = await database;
    final maps = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
    );
    if (maps.isEmpty) return null;
    return User.fromMap(maps.first);
  }

  /// Lista todos os usuários ativos
  Future<List<User>> getAllUsers() async {
    final db = await database;
    final maps = await db.query(
      'users',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'name ASC',
    );
    return maps.map((map) => User.fromMap(map)).toList();
  }

  /// Atualiza um usuário existente
  Future<void> updateUser(User user) async {
    final db = await database;
    await db.update(
      'users',
      user.toMap(),
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  // ============================================================================
  // OPERAÇÕES DE INVENTÁRIO
  // ============================================================================

  /// Insere um novo inventário no banco
  Future<void> insertInventory(Inventory inventory) async {
    final db = await database;
    await db.insert(
      'inventories',
      inventory.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Busca um inventário pelo ID
  Future<Inventory?> getInventoryById(String id) async {
    final db = await database;
    final maps = await db.query(
      'inventories',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isEmpty) return null;
    return Inventory.fromMap(maps.first);
  }

  /// Lista todos os inventários
  Future<List<Inventory>> getAllInventories() async {
    final db = await database;
    final maps = await db.query('inventories', orderBy: 'opened_at DESC');
    return maps.map((map) => Inventory.fromMap(map)).toList();
  }

  /// Busca o inventário aberto atual (se existir)
  Future<Inventory?> getOpenInventory() async {
    final db = await database;
    final maps = await db.query(
      'inventories',
      where: 'status = ?',
      whereArgs: ['open'],
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Inventory.fromMap(maps.first);
  }

  /// Atualiza um inventário existente
  Future<void> updateInventory(Inventory inventory) async {
    final db = await database;
    await db.update(
      'inventories',
      inventory.toMap(),
      where: 'id = ?',
      whereArgs: [inventory.id],
    );
  }

  /// Atualiza as estatísticas do inventário
  Future<void> updateInventoryStats(String inventoryId) async {
    final db = await database;

    // Total de produtos
    final totalProducts =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(*) FROM products WHERE inventory_id = ?',
            [inventoryId],
          ),
        ) ??
        0;

    // Produtos contados (com pelo menos uma contagem)
    final countedProducts =
        Sqflite.firstIntValue(
          await db.rawQuery(
            'SELECT COUNT(DISTINCT product_id) FROM counts WHERE inventory_id = ?',
            [inventoryId],
          ),
        ) ??
        0;

    // Divergências (produtos onde quantidade contada != teórica)
    final divergences =
        Sqflite.firstIntValue(
          await db.rawQuery(
            '''
      SELECT COUNT(*) FROM (
        SELECT p.id, p.theoretical_quantity,
          COALESCE(
            (SELECT c.counted_quantity FROM counts c 
             WHERE c.product_id = p.id AND c.count_number = 3 LIMIT 1),
            (SELECT c1.counted_quantity FROM counts c1 
             WHERE c1.product_id = p.id AND c1.count_number = 1 
             AND EXISTS (SELECT 1 FROM counts c2 WHERE c2.product_id = p.id 
                         AND c2.count_number = 2 AND c2.counted_quantity = c1.counted_quantity)),
            (SELECT c.counted_quantity FROM counts c 
             WHERE c.product_id = p.id AND c.count_number = 1 
             AND c.counted_quantity = p.theoretical_quantity LIMIT 1)
          ) as final_quantity
        FROM products p
        WHERE p.inventory_id = ?
      ) WHERE final_quantity IS NOT NULL AND final_quantity != theoretical_quantity
    ''',
            [inventoryId],
          ),
        ) ??
        0;

    await db.update(
      'inventories',
      {
        'total_products': totalProducts,
        'counted_products': countedProducts,
        'divergences': divergences,
      },
      where: 'id = ?',
      whereArgs: [inventoryId],
    );
  }

  // ============================================================================
  // OPERAÇÕES DE PRODUTO
  // ============================================================================

  /// Insere um novo produto no banco
  Future<int> insertProduct(Product product) async {
    final db = await database;
    return await db.insert(
      'products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Insere múltiplos produtos de uma vez (batch)
  Future<void> insertProducts(List<Product> products) async {
    final db = await database;
    final batch = db.batch();
    for (final product in products) {
      batch.insert(
        'products',
        product.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  /// Busca um produto pelo ID
  Future<Product?> getProductById(int id) async {
    final db = await database;
    final maps = await db.query('products', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Product.fromMap(maps.first);
  }

  /// Busca produtos pelo EAN em um inventário
  Future<List<Product>> getProductsByEan(String ean, String inventoryId) async {
    final db = await database;
    final maps = await db.query(
      'products',
      where: 'ean = ? AND inventory_id = ?',
      whereArgs: [ean, inventoryId],
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  /// Busca produtos por local em um inventário
  Future<List<Product>> getProductsByLocation(
    String location,
    String inventoryId,
  ) async {
    final db = await database;
    final maps = await db.query(
      'products',
      where: 'location = ? AND inventory_id = ?',
      whereArgs: [location, inventoryId],
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  /// Lista todos os produtos de um inventário
  Future<List<Product>> getProductsByInventory(String inventoryId) async {
    final db = await database;
    final maps = await db.query(
      'products',
      where: 'inventory_id = ?',
      whereArgs: [inventoryId],
      orderBy: 'location ASC, sku ASC',
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  /// Lista todos os locais únicos de um inventário
  Future<List<String>> getUniqueLocations(String inventoryId) async {
    final db = await database;
    final maps = await db.rawQuery(
      'SELECT DISTINCT location FROM products WHERE inventory_id = ? ORDER BY location ASC',
      [inventoryId],
    );
    return maps.map((map) => map['location'] as String).toList();
  }

  // ============================================================================
  // OPERAÇÕES DE CONTAGEM
  // ============================================================================

  /// Insere uma nova contagem no banco
  Future<void> insertCount(Count count) async {
    final db = await database;
    await db.insert(
      'counts',
      count.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Busca uma contagem pelo ID
  Future<Count?> getCountById(String id) async {
    final db = await database;
    final maps = await db.query('counts', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Count.fromMap(maps.first);
  }

  /// Busca contagens de um produto específico
  Future<List<Count>> getCountsByProduct(int productId) async {
    final db = await database;
    final maps = await db.query(
      'counts',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'count_number ASC',
    );
    return maps.map((map) => Count.fromMap(maps.first)).toList();
  }

  /// Busca contagens de um inventário
  Future<List<Count>> getCountsByInventory(String inventoryId) async {
    final db = await database;
    final maps = await db.query(
      'counts',
      where: 'inventory_id = ?',
      whereArgs: [inventoryId],
      orderBy: 'counted_at DESC',
    );
    return maps.map((map) => Count.fromMap(map)).toList();
  }

  /// Busca a última contagem de um produto
  Future<Count?> getLastCountForProduct(int productId) async {
    final db = await database;
    final maps = await db.query(
      'counts',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'count_number DESC',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return Count.fromMap(maps.first);
  }

  /// Verifica se um usuário já fez contagem de um produto
  Future<bool> hasUserCountedProduct(int productId, String userId) async {
    final db = await database;
    final count = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM counts WHERE product_id = ? AND user_id = ?',
        [productId, userId],
      ),
    );
    return (count ?? 0) > 0;
  }

  /// Busca o resumo de contagens de um produto
  Future<ProductCountSummary?> getProductCountSummary(int productId) async {
    final product = await getProductById(productId);
    if (product == null) return null;

    final db = await database;
    final countMaps = await db.query(
      'counts',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'count_number ASC',
    );

    final counts = countMaps.map((map) => Count.fromMap(map)).toList();

    return ProductCountSummary(
      productId: product.id!,
      sku: product.sku,
      ean: product.ean,
      description: product.description,
      location: product.location,
      theoreticalQuantity: product.theoreticalQuantity,
      counts: counts,
    );
  }

  /// Lista produtos pendentes de contagem em um inventário
  Future<List<Product>> getPendingProducts(String inventoryId) async {
    final db = await database;
    final maps = await db.rawQuery(
      '''
      SELECT p.* FROM products p
      WHERE p.inventory_id = ?
      AND NOT EXISTS (
        SELECT 1 FROM counts c WHERE c.product_id = p.id
      )
      ORDER BY p.location ASC, p.sku ASC
    ''',
      [inventoryId],
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  /// Lista produtos com divergência pendente de resolução
  Future<List<ProductCountSummary>> getDivergentProducts(
    String inventoryId,
  ) async {
    final db = await database;

    // Busca produtos que precisam de mais contagens
    final maps = await db.rawQuery(
      '''
      SELECT p.* FROM products p
      WHERE p.inventory_id = ?
      AND EXISTS (
        SELECT 1 FROM counts c1 WHERE c1.product_id = p.id AND c1.count_number = 1
      )
      AND (
        -- Precisa de 2ª contagem (1ª diferente do teórico e não tem 2ª)
        (
          EXISTS (
            SELECT 1 FROM counts c1 WHERE c1.product_id = p.id 
            AND c1.count_number = 1 AND c1.counted_quantity != p.theoretical_quantity
          )
          AND NOT EXISTS (
            SELECT 1 FROM counts c2 WHERE c2.product_id = p.id AND c2.count_number = 2
          )
        )
        OR
        -- Precisa de 3ª contagem (1ª e 2ª diferentes e não tem 3ª)
        (
          EXISTS (
            SELECT 1 FROM counts c1, counts c2 
            WHERE c1.product_id = p.id AND c2.product_id = p.id
            AND c1.count_number = 1 AND c2.count_number = 2
            AND c1.counted_quantity != c2.counted_quantity
          )
          AND NOT EXISTS (
            SELECT 1 FROM counts c3 WHERE c3.product_id = p.id AND c3.count_number = 3
          )
        )
      )
      ORDER BY p.location ASC, p.sku ASC
    ''',
      [inventoryId],
    );

    final summaries = <ProductCountSummary>[];
    for (final map in maps) {
      final product = Product.fromMap(map);
      final summary = await getProductCountSummary(product.id!);
      if (summary != null) {
        summaries.add(summary);
      }
    }
    return summaries;
  }

  // ============================================================================
  // OPERAÇÕES DE RELATÓRIO E EXPORTAÇÃO
  // ============================================================================

  /// Busca todos os dados para exportação de relatório
  Future<List<Map<String, dynamic>>> getExportData(String inventoryId) async {
    final db = await database;
    return await db.rawQuery(
      '''
      SELECT 
        p.sku,
        p.ean,
        p.location,
        p.description,
        p.theoretical_quantity,
        c1.counted_quantity as count1_quantity,
        c1.user_name as count1_user,
        c1.counted_at as count1_date,
        c2.counted_quantity as count2_quantity,
        c2.user_name as count2_user,
        c2.counted_at as count2_date,
        c3.counted_quantity as count3_quantity,
        c3.user_name as count3_user,
        c3.counted_at as count3_date,
        COALESCE(
          c3.counted_quantity,
          CASE WHEN c1.counted_quantity = c2.counted_quantity THEN c1.counted_quantity ELSE NULL END,
          CASE WHEN c1.counted_quantity = p.theoretical_quantity THEN c1.counted_quantity ELSE NULL END
        ) as final_quantity
      FROM products p
      LEFT JOIN counts c1 ON c1.product_id = p.id AND c1.count_number = 1
      LEFT JOIN counts c2 ON c2.product_id = p.id AND c2.count_number = 2
      LEFT JOIN counts c3 ON c3.product_id = p.id AND c3.count_number = 3
      WHERE p.inventory_id = ?
      ORDER BY p.location ASC, p.sku ASC
    ''',
      [inventoryId],
    );
  }

  // ============================================================================
  // OPERAÇÕES DE BACKUP E MANUTENÇÃO
  // ============================================================================

  /// Exporta todos os dados do banco para backup
  Future<Map<String, List<Map<String, dynamic>>>> exportAllData() async {
    final db = await database;
    return {
      'users': await db.query('users'),
      'inventories': await db.query('inventories'),
      'products': await db.query('products'),
      'counts': await db.query('counts'),
    };
  }

  /// Limpa todos os dados do banco (usar com cuidado!)
  Future<void> clearAllData() async {
    final db = await database;
    await db.delete('counts');
    await db.delete('products');
    await db.delete('inventories');
    // Não deleta usuários por padrão
  }

  /// Fecha a conexão com o banco de dados
  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}

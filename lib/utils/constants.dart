/// ============================================================================
/// EasyStocktake - Constantes do Aplicativo
/// ============================================================================
/// Define constantes globais utilizadas em todo o aplicativo.
/// ============================================================================
library;

/// Constantes do aplicativo
class AppConstants {
  // Impede instanciação
  AppConstants._();

  /// Nome do aplicativo
  static const String appName = 'EasyStocktake';

  /// Versão do aplicativo
  static const String appVersion = '1.0.0';

  /// Nome do banco de dados
  static const String databaseName = 'easystocktake.db';

  /// Versão do banco de dados
  static const int databaseVersion = 1;

  /// Chaves do SharedPreferences
  static const String prefThemeMode = 'theme_mode';
  static const String prefLastUserId = 'last_user_id';
  static const String prefLastInventoryId = 'last_inventory_id';

  /// Configurações do Microsoft Entra (MSAL)
  /// IMPORTANTE: Substitua estes valores pelos seus valores reais do Azure AD
  static const String msalClientId = 'YOUR_CLIENT_ID_HERE';
  static const String msalTenantId = 'YOUR_TENANT_ID_HERE';
  static const String msalRedirectUri =
      'msauth://com.example.stoketake/callback';
  static const List<String> msalScopes = ['User.Read'];

  /// Formatação de data/hora
  static const String dateFormat = 'dd/MM/yyyy';
  static const String timeFormat = 'HH:mm';
  static const String dateTimeFormat = 'dd/MM/yyyy HH:mm';

  /// Limites
  static const int maxCountAttempts = 3;
  static const int searchDebounceMs = 300;
}

/// Mensagens do aplicativo
class AppMessages {
  // Impede instanciação
  AppMessages._();

  // Sucesso
  static const String inventoryCreated = 'Inventário criado com sucesso!';
  static const String inventoryClosed = 'Inventário fechado com sucesso!';
  static const String countRegistered = 'Contagem registrada!';
  static const String exportSuccess = 'Relatório exportado com sucesso!';
  static const String importSuccess = 'Produtos importados com sucesso!';

  // Erros
  static const String errorGeneric = 'Ocorreu um erro. Tente novamente.';
  static const String errorNetwork = 'Erro de conexão. Verifique sua internet.';
  static const String errorLogin = 'Erro ao fazer login. Tente novamente.';
  static const String errorNoInventory = 'Nenhum inventário aberto encontrado.';
  static const String errorProductNotFound = 'Produto não encontrado.';
  static const String errorInvalidQuantity = 'Quantidade inválida.';
  static const String errorExport = 'Erro ao exportar relatório.';
  static const String errorImport = 'Erro ao importar arquivo.';

  // Confirmações
  static const String confirmCloseInventory =
      'Tem certeza que deseja fechar este inventário? '
      'Esta ação não pode ser desfeita.';
  static const String confirmLogout =
      'Tem certeza que deseja sair do aplicativo?';
  static const String confirmClearData =
      'Tem certeza que deseja limpar todos os dados? '
      'Esta ação não pode ser desfeita.';

  // Informações
  static const String noProductsCounted = 'Nenhum produto contado ainda.';
  static const String noDivergences = 'Nenhuma divergência encontrada.';
  static const String noInventoryHistory = 'Nenhum inventário anterior.';
  static const String scanBarcode = 'Escaneie o código de barras do produto';
  static const String enterLocation = 'Digite a localização do produto';
}

/// Rotas do aplicativo
class AppRoutes {
  // Impede instanciação
  AppRoutes._();

  static const String login = '/login';
  static const String home = '/';
  static const String count = '/count';
  static const String createInventory = '/create-inventory';
  static const String products = '/products';
  static const String divergences = '/divergences';
  static const String history = '/history';
  static const String settings = '/settings';
}

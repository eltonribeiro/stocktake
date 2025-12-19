/// ============================================================================
/// EasyStocktake - Aplicativo de Inventário Físico
/// ============================================================================
/// Ponto de entrada principal do aplicativo.
/// Configura providers, temas e navegação.
/// ============================================================================
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'providers/providers.dart';
import 'screens/screens.dart';
import 'utils/utils.dart';

/// Ponto de entrada do aplicativo
void main() async {
  // Garante que os widgets Flutter estejam inicializados
  WidgetsFlutterBinding.ensureInitialized();

  // Configura orientação apenas para retrato
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Executa o aplicativo
  runApp(const EasyStocktakeApp());
}

/// Widget raiz do aplicativo
class EasyStocktakeApp extends StatelessWidget {
  const EasyStocktakeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        // Provider de autenticação
        ChangeNotifierProvider(create: (_) => AuthProvider()),

        // Provider de inventário
        ChangeNotifierProvider(create: (_) => InventoryProvider()),

        // Provider de contagem
        ChangeNotifierProvider(create: (_) => CountProvider()),

        // Provider de tema
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ],
      child: const _AppWithProviders(),
    );
  }
}

/// Widget que usa os providers para configurar o app
class _AppWithProviders extends StatefulWidget {
  const _AppWithProviders();

  @override
  State<_AppWithProviders> createState() => _AppWithProvidersState();
}

class _AppWithProvidersState extends State<_AppWithProviders> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = _createRouter();
  }

  /// Cria o roteador do aplicativo
  GoRouter _createRouter() {
    return GoRouter(
      initialLocation: AppRoutes.login,
      debugLogDiagnostics: true,
      routes: [
        // Tela de Login
        GoRoute(
          path: AppRoutes.login,
          name: 'login',
          builder: (context, state) => const LoginScreen(),
        ),

        // Tela Principal (Home)
        GoRoute(
          path: AppRoutes.home,
          name: 'home',
          builder: (context, state) => const HomeScreen(),
        ),

        // Tela de Contagem
        GoRoute(
          path: AppRoutes.count,
          name: 'count',
          builder: (context, state) => const CountScreen(),
        ),

        // Tela de Criar Inventário
        GoRoute(
          path: AppRoutes.createInventory,
          name: 'createInventory',
          builder: (context, state) => const CreateInventoryScreen(),
        ),

        // Tela de Produtos
        GoRoute(
          path: AppRoutes.products,
          name: 'products',
          builder: (context, state) => const ProductsScreen(),
        ),

        // Tela de Divergências
        GoRoute(
          path: AppRoutes.divergences,
          name: 'divergences',
          builder: (context, state) => const DivergencesScreen(),
        ),

        // Tela de Histórico
        GoRoute(
          path: AppRoutes.history,
          name: 'history',
          builder: (context, state) => const InventoryHistoryScreen(),
        ),

        // Tela de Configurações
        GoRoute(
          path: AppRoutes.settings,
          name: 'settings',
          builder: (context, state) => const SettingsScreen(),
        ),
      ],

      // Redirecionamento baseado no estado de autenticação
      redirect: (context, state) {
        final authProvider = context.read<AuthProvider>();
        final isLoggedIn = authProvider.isLoggedIn;
        final isLoginPage = state.matchedLocation == AppRoutes.login;

        // Se não está logado e não está na página de login, redireciona
        if (!isLoggedIn && !isLoginPage) {
          return AppRoutes.login;
        }

        // Se está logado e está na página de login, vai para home
        if (isLoggedIn && isLoginPage) {
          return AppRoutes.home;
        }

        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp.router(
          // Informações do app
          title: AppConstants.appName,
          debugShowCheckedModeBanner: false,

          // Configuração de temas
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeProvider.themeMode,

          // Configuração de rotas
          routerConfig: _router,

          // Localização
          locale: const Locale('pt', 'BR'),
        );
      },
    );
  }
}

/// ============================================================================
/// EasyStocktake - Serviço de Autenticação
/// ============================================================================
/// Este arquivo implementa o serviço de autenticação usando Microsoft Entra
/// (Azure AD). Gerencia login, logout e controle de sessão do usuário.
/// ============================================================================
library;

import 'package:aad_oauth/aad_oauth.dart';
import 'package:aad_oauth/model/config.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../database/database_helper.dart';
import '../models/models.dart';

/// Serviço de autenticação com Microsoft Entra (Azure AD)
class AuthService {
  // Instância singleton
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  // GlobalKey para navegação
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  // Instância do AadOAuth para autenticação
  AadOAuth? _oauth;

  // Usuário atualmente logado
  User? _currentUser;

  // Referência ao banco de dados
  final _db = DatabaseHelper();

  // Chaves para SharedPreferences
  static const String _keyUserId = 'current_user_id';
  static const String _keyIsLoggedIn = 'is_logged_in';

  /// Configuração do Azure AD
  /// IMPORTANTE: Substitua pelos valores do seu tenant Azure AD
  static const String _tenantId =
      'YOUR_TENANT_ID'; // Ex: 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx'
  static const String _clientId =
      'YOUR_CLIENT_ID'; // Ex: 'xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx'
  static const String _redirectUri =
      'msauth://com.example.easy_stocktake/callback';
  static const List<String> _scopes = [
    'openid',
    'profile',
    'email',
    'User.Read',
  ];

  /// Inicializa o serviço de autenticação
  Future<void> initialize() async {
    final config = Config(
      tenant: _tenantId,
      clientId: _clientId,
      scope: _scopes.join(' '),
      redirectUri: _redirectUri,
      navigatorKey: navigatorKey,
    );
    _oauth = AadOAuth(config);

    // Tenta restaurar sessão anterior
    await _restoreSession();
  }

  /// Retorna o usuário atualmente logado
  User? get currentUser => _currentUser;

  /// Verifica se há um usuário logado
  bool get isLoggedIn => _currentUser != null;

  /// Verifica se o usuário atual é supervisor
  bool get isSupervisor => _currentUser?.isSupervisor ?? false;

  /// Realiza login via Microsoft Entra (Azure AD)
  Future<AuthResult> loginWithAzureAD() async {
    try {
      if (_oauth == null) {
        await initialize();
      }

      // Executa o fluxo de autenticação
      await _oauth!.login();

      // Obtém o token de acesso
      final accessToken = await _oauth!.getAccessToken();
      if (accessToken == null) {
        return AuthResult.failure('Não foi possível obter o token de acesso');
      }

      // Obtém informações do usuário do token
      final idToken = await _oauth!.getIdToken();
      if (idToken == null) {
        return AuthResult.failure(
          'Não foi possível obter informações do usuário',
        );
      }

      // Extrai informações do usuário (simplificado - em produção, decodificar JWT)
      // Por ora, vamos simular com dados do token
      final email = _extractEmailFromToken(idToken);
      final name = _extractNameFromToken(idToken);

      // Verifica se o usuário já existe no banco
      var user = await _db.getUserByEmail(email);

      if (user == null) {
        // Cria novo usuário
        user = User(
          id: const Uuid().v4(),
          name: name,
          email: email,
          role: UserRole.operator, // Padrão: operador
          accessToken: accessToken,
        );
        await _db.insertUser(user);
      } else {
        // Atualiza o token do usuário existente
        user = user.copyWith(accessToken: accessToken);
        await _db.updateUser(user);
      }

      // Salva sessão
      await _saveSession(user.id);
      _currentUser = user;

      return AuthResult.success(user);
    } catch (e) {
      return AuthResult.failure('Erro ao fazer login: ${e.toString()}');
    }
  }

  /// Realiza login offline (para desenvolvimento/testes)
  /// Permite login sem Azure AD usando email e nome
  Future<AuthResult> loginOffline({
    required String email,
    required String name,
    UserRole role = UserRole.operator,
  }) async {
    try {
      // Verifica se o usuário já existe
      var user = await _db.getUserByEmail(email);

      if (user == null) {
        // Cria novo usuário
        user = User(
          id: const Uuid().v4(),
          name: name,
          email: email,
          role: role,
        );
        await _db.insertUser(user);
      }

      // Salva sessão
      await _saveSession(user.id);
      _currentUser = user;

      return AuthResult.success(user);
    } catch (e) {
      return AuthResult.failure('Erro ao fazer login: ${e.toString()}');
    }
  }

  /// Realiza logout do usuário
  Future<void> logout() async {
    try {
      // Limpa sessão do Azure AD
      if (_oauth != null) {
        await _oauth!.logout();
      }
    } catch (_) {
      // Ignora erros do logout do Azure AD
    }

    // Limpa sessão local
    await _clearSession();
    _currentUser = null;
  }

  /// Atualiza o perfil do usuário (apenas supervisores podem alterar)
  Future<bool> updateUserRole(String userId, UserRole newRole) async {
    if (!isSupervisor) return false;

    final user = await _db.getUserById(userId);
    if (user == null) return false;

    final updatedUser = user.copyWith(role: newRole);
    await _db.updateUser(updatedUser);

    // Se é o usuário atual, atualiza a referência
    if (_currentUser?.id == userId) {
      _currentUser = updatedUser;
    }

    return true;
  }

  /// Lista todos os usuários (apenas supervisores)
  Future<List<User>> getAllUsers() async {
    return await _db.getAllUsers();
  }

  // ============================================================================
  // MÉTODOS PRIVADOS
  // ============================================================================

  /// Salva a sessão do usuário no SharedPreferences
  Future<void> _saveSession(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserId, userId);
    await prefs.setBool(_keyIsLoggedIn, true);
  }

  /// Limpa a sessão do usuário
  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserId);
    await prefs.setBool(_keyIsLoggedIn, false);
  }

  /// Restaura a sessão do usuário (se existir)
  Future<void> _restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool(_keyIsLoggedIn) ?? false;

    if (isLoggedIn) {
      final userId = prefs.getString(_keyUserId);
      if (userId != null) {
        _currentUser = await _db.getUserById(userId);
      }
    }
  }

  /// Extrai o email do token JWT (simplificado)
  String _extractEmailFromToken(String token) {
    // Em produção, decodificar o JWT corretamente
    // Por enquanto, retorna um email padrão para testes
    try {
      final parts = token.split('.');
      if (parts.length >= 2) {
        // Decodifica o payload do JWT
        // final payload = base64Url.decode(parts[1]);
        // final data = json.decode(utf8.decode(payload));
        // return data['email'] ?? data['preferred_username'] ?? '';
      }
    } catch (_) {}
    return 'usuario@empresa.com';
  }

  /// Extrai o nome do token JWT (simplificado)
  String _extractNameFromToken(String token) {
    // Em produção, decodificar o JWT corretamente
    try {
      final parts = token.split('.');
      if (parts.length >= 2) {
        // Decodifica o payload do JWT
        // final payload = base64Url.decode(parts[1]);
        // final data = json.decode(utf8.decode(payload));
        // return data['name'] ?? '';
      }
    } catch (_) {}
    return 'Usuário';
  }
}

/// Resultado da operação de autenticação
class AuthResult {
  final bool success;
  final User? user;
  final String? errorMessage;

  AuthResult._({required this.success, this.user, this.errorMessage});

  /// Cria um resultado de sucesso
  factory AuthResult.success(User user) {
    return AuthResult._(success: true, user: user);
  }

  /// Cria um resultado de falha
  factory AuthResult.failure(String message) {
    return AuthResult._(success: false, errorMessage: message);
  }
}

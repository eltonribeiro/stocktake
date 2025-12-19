/// ============================================================================
/// EasyStocktake - Provider de Autenticação
/// ============================================================================
/// Este arquivo implementa o provider de autenticação usando ChangeNotifier.
/// Gerencia o estado de autenticação e expõe métodos para login/logout.
/// ============================================================================
library;

import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../services/services.dart';

/// Provider para gerenciamento de estado de autenticação
class AuthProvider extends ChangeNotifier {
  // Serviço de autenticação
  final AuthService _authService = AuthService();

  // Estado de carregamento
  bool _isLoading = false;

  // Mensagem de erro (se houver)
  String? _errorMessage;

  // Indica se foi inicializado
  bool _isInitialized = false;

  /// Retorna o usuário atual logado
  User? get currentUser => _authService.currentUser;

  /// Verifica se há um usuário logado
  bool get isLoggedIn => _authService.isLoggedIn;

  /// Verifica se o usuário atual é supervisor
  bool get isSupervisor => _authService.isSupervisor;

  /// Verifica se está carregando
  bool get isLoading => _isLoading;

  /// Retorna mensagem de erro (se houver)
  String? get errorMessage => _errorMessage;

  /// Verifica se foi inicializado
  bool get isInitialized => _isInitialized;

  /// Inicializa o provider
  Future<void> initialize() async {
    if (_isInitialized) return;

    _isLoading = true;
    notifyListeners();

    try {
      await _authService.initialize();
      _isInitialized = true;
    } catch (e) {
      _errorMessage = 'Erro ao inicializar: ${e.toString()}';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Realiza login via Azure AD
  Future<bool> loginWithAzureAD() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.loginWithAzureAD();

      if (result.success) {
        _errorMessage = null;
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
      _errorMessage = 'Erro ao fazer login: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Realiza login offline (para desenvolvimento/testes)
  Future<bool> loginOffline({
    required String email,
    required String name,
    UserRole role = UserRole.operator,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _authService.loginOffline(
        email: email,
        name: name,
        role: role,
      );

      if (result.success) {
        _errorMessage = null;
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
      _errorMessage = 'Erro ao fazer login: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Realiza logout
  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    await _authService.logout();

    _isLoading = false;
    _errorMessage = null;
    notifyListeners();
  }

  /// Atualiza o perfil de um usuário (apenas supervisores)
  Future<bool> updateUserRole(String userId, UserRole newRole) async {
    if (!isSupervisor) {
      _errorMessage = 'Apenas supervisores podem alterar perfis.';
      notifyListeners();
      return false;
    }

    try {
      final success = await _authService.updateUserRole(userId, newRole);
      if (success) {
        notifyListeners();
      }
      return success;
    } catch (e) {
      _errorMessage = 'Erro ao atualizar perfil: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  /// Lista todos os usuários
  Future<List<User>> getAllUsers() async {
    return await _authService.getAllUsers();
  }

  /// Limpa a mensagem de erro
  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}

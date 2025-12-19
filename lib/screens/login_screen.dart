/// ============================================================================
/// EasyStocktake - Tela de Login
/// ============================================================================
/// Esta tela permite o login do usuário via Microsoft Entra (Azure AD)
/// ou login offline para desenvolvimento/testes.
/// ============================================================================
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/providers.dart';

/// Tela de login do aplicativo
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Controladores para modo offline
  final _emailController = TextEditingController();
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  // Modo de login selecionado
  bool _isOfflineMode = true; // Inicia em modo offline para desenvolvimento

  // Perfil selecionado (modo offline)
  UserRole _selectedRole = UserRole.operator;

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Consumer<AuthProvider>(
          builder: (context, authProvider, child) {
            return Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Logo e título
                    _buildHeader(),

                    const SizedBox(height: 48),

                    // Card de login
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Seletor de modo de login
                            _buildModeSelector(),

                            const SizedBox(height: 24),

                            // Formulário de login
                            if (_isOfflineMode)
                              _buildOfflineLoginForm(authProvider)
                            else
                              _buildAzureADLogin(authProvider),

                            // Mensagem de erro
                            if (authProvider.errorMessage != null) ...[
                              const SizedBox(height: 16),
                              _buildErrorMessage(authProvider.errorMessage!),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Constrói o cabeçalho com logo e título
  Widget _buildHeader() {
    return Column(
      children: [
        // Ícone do app
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primary,
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Icon(Icons.inventory_2, size: 60, color: Colors.white),
        ),

        const SizedBox(height: 24),

        // Título
        Text(
          'EasyStocktake',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),

        const SizedBox(height: 8),

        // Subtítulo
        Text(
          'Inventário Físico de Produtos',
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(color: Colors.grey[600]),
        ),
      ],
    );
  }

  /// Constrói o seletor de modo de login
  Widget _buildModeSelector() {
    return SegmentedButton<bool>(
      segments: const [
        ButtonSegment(
          value: true,
          label: Text('Modo Offline'),
          icon: Icon(Icons.person),
        ),
        ButtonSegment(
          value: false,
          label: Text('Azure AD'),
          icon: Icon(Icons.cloud),
        ),
      ],
      selected: {_isOfflineMode},
      onSelectionChanged: (selected) {
        setState(() {
          _isOfflineMode = selected.first;
        });
      },
    );
  }

  /// Constrói o formulário de login offline
  Widget _buildOfflineLoginForm(AuthProvider authProvider) {
    return Form(
      key: _formKey,
      child: Column(
        children: [
          // Campo de nome
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Nome',
              prefixIcon: Icon(Icons.person_outline),
              border: OutlineInputBorder(),
            ),
            textCapitalization: TextCapitalization.words,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Informe seu nome';
              }
              return null;
            },
          ),

          const SizedBox(height: 16),

          // Campo de email
          TextFormField(
            controller: _emailController,
            decoration: const InputDecoration(
              labelText: 'Email',
              prefixIcon: Icon(Icons.email_outlined),
              border: OutlineInputBorder(),
            ),
            keyboardType: TextInputType.emailAddress,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Informe seu email';
              }
              if (!value.contains('@')) {
                return 'Email inválido';
              }
              return null;
            },
          ),

          const SizedBox(height: 16),

          // Seletor de perfil
          DropdownButtonFormField<UserRole>(
            initialValue: _selectedRole,
            decoration: const InputDecoration(
              labelText: 'Perfil',
              prefixIcon: Icon(Icons.badge_outlined),
              border: OutlineInputBorder(),
            ),
            items:
                UserRole.values.map((role) {
                  return DropdownMenuItem(
                    value: role,
                    child: Text(role.displayName),
                  );
                }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _selectedRole = value;
                });
              }
            },
          ),

          const SizedBox(height: 24),

          // Botão de login
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: authProvider.isLoading ? null : _handleOfflineLogin,
              icon:
                  authProvider.isLoading
                      ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                      : const Icon(Icons.login),
              label: Text(authProvider.isLoading ? 'Entrando...' : 'Entrar'),
            ),
          ),
        ],
      ),
    );
  }

  /// Constrói a opção de login com Azure AD
  Widget _buildAzureADLogin(AuthProvider authProvider) {
    return Column(
      children: [
        // Informação
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.blue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(
                Icons.info_outline,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Faça login com sua conta corporativa Microsoft.',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),

        // Botão de login com Azure AD
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            onPressed: authProvider.isLoading ? null : _handleAzureADLogin,
            icon:
                authProvider.isLoading
                    ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                    : const Icon(Icons.login),
            label: Text(
              authProvider.isLoading ? 'Conectando...' : 'Entrar com Microsoft',
            ),
          ),
        ),

        const SizedBox(height: 16),

        // Aviso de configuração
        Text(
          'Configure o Azure AD no arquivo auth_service.dart',
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: Colors.grey),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  /// Constrói a mensagem de erro
  Widget _buildErrorMessage(String message) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: Colors.red),
          const SizedBox(width: 12),
          Expanded(
            child: Text(message, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  /// Processa login offline
  Future<void> _handleOfflineLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();

    final success = await authProvider.loginOffline(
      email: _emailController.text.trim(),
      name: _nameController.text.trim(),
      role: _selectedRole,
    );

    if (success && mounted) {
      // Navega para a home
      // O GoRouter vai detectar a mudança de estado e redirecionar
    }
  }

  /// Processa login com Azure AD
  Future<void> _handleAzureADLogin() async {
    final authProvider = context.read<AuthProvider>();

    final success = await authProvider.loginWithAzureAD();

    if (success && mounted) {
      // Navega para a home
      // O GoRouter vai detectar a mudança de estado e redirecionar
    }
  }
}

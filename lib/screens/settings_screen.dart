/// ============================================================================
/// EasyStocktake - Tela de Configurações
/// ============================================================================
/// Esta tela permite gerenciar configurações do aplicativo,
/// incluindo tema, backup e gerenciamento de usuários.
/// ============================================================================
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/providers.dart';

/// Tela de configurações
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: Consumer3<AuthProvider, ThemeProvider, InventoryProvider>(
        builder: (
          context,
          authProvider,
          themeProvider,
          inventoryProvider,
          child,
        ) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              // Seção de perfil
              _buildSection(context, 'Perfil', Icons.person, [
                _buildProfileCard(context, authProvider),
              ]),

              const SizedBox(height: 24),

              // Seção de aparência
              _buildSection(context, 'Aparência', Icons.palette, [
                _buildThemeSelector(context, themeProvider),
              ]),

              const SizedBox(height: 24),

              // Seção de dados
              _buildSection(context, 'Dados', Icons.storage, [
                _buildDataOptions(context, inventoryProvider),
              ]),

              const SizedBox(height: 24),

              // Seção de gerenciamento (apenas supervisores)
              if (authProvider.isSupervisor)
                _buildSection(
                  context,
                  'Gerenciamento',
                  Icons.admin_panel_settings,
                  [_buildManagementOptions(context, authProvider)],
                ),

              const SizedBox(height: 24),

              // Seção sobre
              _buildSection(context, 'Sobre', Icons.info, [
                _buildAboutCard(context),
              ]),

              const SizedBox(height: 24),

              // Botão de logout
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _showLogoutDialog(context, authProvider),
                  icon: const Icon(Icons.logout, color: Colors.red),
                  label: const Text(
                    'Sair',
                    style: TextStyle(color: Colors.red),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Colors.red),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Constrói uma seção
  Widget _buildSection(
    BuildContext context,
    String title,
    IconData icon,
    List<Widget> children,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 8),
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }

  /// Card de perfil
  Widget _buildProfileCard(BuildContext context, AuthProvider authProvider) {
    final user = authProvider.currentUser;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                user?.name.substring(0, 1).toUpperCase() ?? 'U',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?.name ?? 'Usuário',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?.email ?? '',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color:
                          user?.isSupervisor == true
                              ? Colors.purple.withValues(alpha: 0.1)
                              : Colors.blue.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      user?.role.displayName ?? '',
                      style: TextStyle(
                        color:
                            user?.isSupervisor == true
                                ? Colors.purple
                                : Colors.blue,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Seletor de tema
  Widget _buildThemeSelector(
    BuildContext context,
    ThemeProvider themeProvider,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tema', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 12),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.settings_suggest),
                  label: Text('Sistema'),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode),
                  label: Text('Claro'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode),
                  label: Text('Escuro'),
                ),
              ],
              selected: {themeProvider.themeMode},
              onSelectionChanged: (selected) {
                themeProvider.setThemeMode(selected.first);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Opções de dados
  Widget _buildDataOptions(
    BuildContext context,
    InventoryProvider inventoryProvider,
  ) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.backup),
            title: const Text('Criar Backup'),
            subtitle: const Text('Exportar dados para CSV'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () async {
              final result = await inventoryProvider.exportBackup();
              if (context.mounted) {
                if (result.success) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Backup criado: ${result.fileName}'),
                      backgroundColor: Colors.green,
                      action: SnackBarAction(
                        label: 'Compartilhar',
                        textColor: Colors.white,
                        onPressed: () {
                          inventoryProvider.shareFile(result.filePath!);
                        },
                      ),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        result.errorMessage ?? 'Erro ao criar backup',
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.cloud_upload),
            title: const Text('Sincronização (Em breve)'),
            subtitle: const Text('Sincronizar com servidor'),
            trailing: const Icon(Icons.chevron_right),
            enabled: false,
            onTap: () {
              // Funcionalidade futura
            },
          ),
        ],
      ),
    );
  }

  /// Opções de gerenciamento (supervisores)
  Widget _buildManagementOptions(
    BuildContext context,
    AuthProvider authProvider,
  ) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.people),
            title: const Text('Gerenciar Usuários'),
            subtitle: const Text('Ver e editar usuários do sistema'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showUserManagement(context, authProvider),
          ),
        ],
      ),
    );
  }

  /// Card sobre o app
  Widget _buildAboutCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.inventory_2,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'EasyStocktake',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Text(
                        'Versão 1.0.0',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Aplicativo para realizar inventário físico de produtos de forma prática, '
              'com controle de contagem de estoque por SKU, garantindo rastreabilidade '
              'e auditoria por operador.',
            ),
            const SizedBox(height: 12),
            Text(
              '© 2025 EasyStocktake',
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  /// Mostra diálogo de logout
  void _showLogoutDialog(BuildContext context, AuthProvider authProvider) {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Sair'),
            content: const Text('Tem certeza que deseja sair do aplicativo?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(context);
                  authProvider.logout();
                },
                style: FilledButton.styleFrom(backgroundColor: Colors.red),
                child: const Text('Sair'),
              ),
            ],
          ),
    );
  }

  /// Mostra gerenciamento de usuários
  void _showUserManagement(BuildContext context, AuthProvider authProvider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder:
          (context) => DraggableScrollableSheet(
            initialChildSize: 0.7,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            expand: false,
            builder: (context, scrollController) {
              return FutureBuilder<List<User>>(
                future: authProvider.getAllUsers(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final users = snapshot.data ?? [];

                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Handle
                        Center(
                          child: Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Título
                        Text(
                          'Gerenciar Usuários',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),

                        const SizedBox(height: 16),

                        // Lista de usuários
                        Expanded(
                          child: ListView.builder(
                            controller: scrollController,
                            itemCount: users.length,
                            itemBuilder: (context, index) {
                              final user = users[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: CircleAvatar(
                                    backgroundColor:
                                        user.isSupervisor
                                            ? Colors.purple
                                            : Colors.blue,
                                    child: Text(
                                      user.name.substring(0, 1).toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  title: Text(user.name),
                                  subtitle: Text(user.email),
                                  trailing: DropdownButton<UserRole>(
                                    value: user.role,
                                    underline: const SizedBox(),
                                    items:
                                        UserRole.values.map((role) {
                                          return DropdownMenuItem(
                                            value: role,
                                            child: Text(role.displayName),
                                          );
                                        }).toList(),
                                    onChanged:
                                        user.id == authProvider.currentUser?.id
                                            ? null
                                            : (newRole) async {
                                              if (newRole != null) {
                                                await authProvider
                                                    .updateUserRole(
                                                      user.id,
                                                      newRole,
                                                    );
                                                if (context.mounted) {
                                                  Navigator.pop(context);
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        'Perfil de ${user.name} atualizado para ${newRole.displayName}',
                                                      ),
                                                      backgroundColor:
                                                          Colors.green,
                                                    ),
                                                  );
                                                }
                                              }
                                            },
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
    );
  }
}

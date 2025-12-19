/// ============================================================================
/// EasyStocktake - Tela Principal (Home)
/// ============================================================================
/// Esta é a tela principal do aplicativo que exibe o dashboard com
/// estatísticas do inventário, acesso rápido às funções principais
/// e navegação para outras telas.
/// ============================================================================
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/providers.dart';

/// Tela principal do aplicativo
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  void initState() {
    super.initState();
    // Carrega dados do inventário atual
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final inventoryProvider = context.read<InventoryProvider>();
    await inventoryProvider.initialize();

    if (inventoryProvider.hasOpenInventory && mounted) {
      final countProvider = context.read<CountProvider>();
      await countProvider.refreshData(inventoryProvider.currentInventory!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('EasyStocktake'),
        actions: [
          // Botão de tema
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) {
              return IconButton(
                icon: Icon(
                  themeProvider.isDarkMode ? Icons.light_mode : Icons.dark_mode,
                ),
                onPressed: () => themeProvider.toggleTheme(),
                tooltip: 'Alternar tema',
              );
            },
          ),

          // Menu de usuário
          Consumer<AuthProvider>(
            builder: (context, authProvider, child) {
              return PopupMenuButton<String>(
                icon: const Icon(Icons.account_circle),
                itemBuilder:
                    (context) => <PopupMenuEntry<String>>[
                      PopupMenuItem<String>(
                        enabled: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              authProvider.currentUser?.name ?? 'Usuário',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              authProvider.currentUser?.role.displayName ?? '',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      const PopupMenuDivider(),
                      PopupMenuItem<String>(
                        onTap: () => context.push('/settings'),
                        child: const ListTile(
                          leading: Icon(Icons.settings),
                          title: Text('Configurações'),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      PopupMenuItem<String>(
                        onTap: () async {
                          await authProvider.logout();
                        },
                        child: const ListTile(
                          leading: Icon(Icons.logout, color: Colors.red),
                          title: Text(
                            'Sair',
                            style: TextStyle(color: Colors.red),
                          ),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ],
              );
            },
          ),
        ],
      ),
      body: Consumer2<InventoryProvider, AuthProvider>(
        builder: (context, inventoryProvider, authProvider, child) {
          if (inventoryProvider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: _loadData,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Card de boas-vindas
                  _buildWelcomeCard(authProvider),

                  const SizedBox(height: 16),

                  // Status do inventário
                  if (inventoryProvider.hasOpenInventory)
                    _buildInventoryStatusCard(inventoryProvider)
                  else
                    _buildNoInventoryCard(),

                  const SizedBox(height: 16),

                  // Dashboard de estatísticas
                  if (inventoryProvider.hasOpenInventory)
                    _buildStatsCards(inventoryProvider),

                  const SizedBox(height: 16),

                  // Ações rápidas
                  _buildQuickActions(inventoryProvider, authProvider),

                  // Mensagens de sucesso/erro
                  if (inventoryProvider.successMessage != null) ...[
                    const SizedBox(height: 16),
                    Card(
                      color: Colors.green.shade100,
                      child: ListTile(
                        leading: const Icon(
                          Icons.check_circle,
                          color: Colors.green,
                        ),
                        title: Text(inventoryProvider.successMessage!),
                        trailing: IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => inventoryProvider.clearMessages(),
                        ),
                      ),
                    ),
                  ],

                  if (inventoryProvider.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    Card(
                      color: Colors.red.shade100,
                      child: ListTile(
                        leading: const Icon(Icons.error, color: Colors.red),
                        title: Text(inventoryProvider.errorMessage!),
                        trailing: IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => inventoryProvider.clearMessages(),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),

      // FAB para nova contagem
      floatingActionButton: Consumer<InventoryProvider>(
        builder: (context, inventoryProvider, child) {
          if (!inventoryProvider.hasOpenInventory) return const SizedBox();

          return FloatingActionButton.extended(
            onPressed: () => context.push('/count'),
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Nova Contagem'),
          );
        },
      ),
    );
  }

  /// Card de boas-vindas
  Widget _buildWelcomeCard(AuthProvider authProvider) {
    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 12) {
      greeting = 'Bom dia';
    } else if (hour < 18) {
      greeting = 'Boa tarde';
    } else {
      greeting = 'Boa noite';
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 30,
              backgroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                authProvider.currentUser?.name.substring(0, 1).toUpperCase() ??
                    'U',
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
                    '$greeting, ${authProvider.currentUser?.name.split(' ').first ?? 'Usuário'}!',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        authProvider.isSupervisor
                            ? Icons.supervisor_account
                            : Icons.person,
                        size: 16,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        authProvider.currentUser?.role.displayName ?? '',
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Card de status do inventário aberto
  Widget _buildInventoryStatusCard(InventoryProvider inventoryProvider) {
    final inventory = inventoryProvider.currentInventory!;

    return Card(
      color: Theme.of(context).colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.inventory,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Inventário Aberto',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'ATIVO',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              inventory.name,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.calendar_today,
                  size: 14,
                  color: Theme.of(
                    context,
                  ).colorScheme.onPrimaryContainer.withValues(alpha: 0.7),
                ),
                const SizedBox(width: 4),
                Text(
                  'Aberto em ${_formatDate(inventory.openedAt)}',
                  style: TextStyle(
                    color: Theme.of(
                      context,
                    ).colorScheme.onPrimaryContainer.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Card quando não há inventário aberto
  Widget _buildNoInventoryCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.inventory_2_outlined, size: 64, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'Nenhum inventário aberto',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Text(
              'Crie um novo inventário para começar as contagens.',
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.push('/inventory/create'),
              icon: const Icon(Icons.add),
              label: const Text('Criar Inventário'),
            ),
          ],
        ),
      ),
    );
  }

  /// Cards de estatísticas
  Widget _buildStatsCards(InventoryProvider inventoryProvider) {
    final stats = inventoryProvider.stats;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Dashboard',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        // Barra de progresso
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Progresso Geral'),
                    Text(
                      '${stats.progressPercentage.toStringAsFixed(1)}%',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LinearProgressIndicator(
                  value: stats.progressPercentage / 100,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(4),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 12),

        // Grid de cards
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _buildStatCard(
              'Total',
              stats.totalProducts.toString(),
              Icons.inventory_2,
              Colors.blue,
            ),
            _buildStatCard(
              'Contados',
              stats.countedProducts.toString(),
              Icons.check_circle,
              Colors.green,
            ),
            _buildStatCard(
              'Pendentes',
              stats.pendingProducts.toString(),
              Icons.pending,
              Colors.orange,
            ),
            _buildStatCard(
              'Divergências',
              stats.divergentProducts.toString(),
              Icons.warning,
              Colors.red,
            ),
          ],
        ),
      ],
    );
  }

  /// Card individual de estatística
  Widget _buildStatCard(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: InkWell(
        onTap: () {
          // Navega para lista específica
          if (label == 'Pendentes') {
            context.push('/products/pending');
          } else if (label == 'Divergências') {
            context.push('/divergences');
          } else if (label == 'Contados' || label == 'Total') {
            context.push('/products');
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: color, size: 24),
                  const SizedBox(width: 8),
                  Text(
                    value,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: Colors.grey[600]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Ações rápidas
  Widget _buildQuickActions(
    InventoryProvider inventoryProvider,
    AuthProvider authProvider,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Ações Rápidas',
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (inventoryProvider.hasOpenInventory) ...[
              // Importar produtos
              ActionChip(
                avatar: const Icon(Icons.upload_file, size: 18),
                label: const Text('Importar Produtos'),
                onPressed: () async {
                  await inventoryProvider.importProducts();
                  if (mounted) {
                    _loadData();
                  }
                },
              ),

              // Ver produtos
              ActionChip(
                avatar: const Icon(Icons.list, size: 18),
                label: const Text('Ver Produtos'),
                onPressed: () => context.push('/products'),
              ),

              // Divergências
              ActionChip(
                avatar: const Icon(Icons.warning_amber, size: 18),
                label: const Text('Divergências'),
                onPressed: () => context.push('/divergences'),
              ),

              // Fechar inventário (apenas supervisores)
              if (authProvider.isSupervisor)
                ActionChip(
                  avatar: const Icon(Icons.lock, size: 18),
                  label: const Text('Fechar Inventário'),
                  onPressed: () => _showCloseInventoryDialog(),
                ),
            ] else ...[
              // Criar inventário
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: const Text('Novo Inventário'),
                onPressed: () => context.push('/inventory/create'),
              ),

              // Histórico
              ActionChip(
                avatar: const Icon(Icons.history, size: 18),
                label: const Text('Histórico'),
                onPressed: () => context.push('/inventory/history'),
              ),
            ],

            // Backup
            ActionChip(
              avatar: const Icon(Icons.backup, size: 18),
              label: const Text('Backup'),
              onPressed: () async {
                final result = await inventoryProvider.exportBackup();
                if (result.success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Backup criado: ${result.fileName}'),
                    ),
                  );
                }
              },
            ),
          ],
        ),
      ],
    );
  }

  /// Diálogo para fechar inventário
  void _showCloseInventoryDialog() {
    showDialog(
      context: context,
      builder:
          (context) => AlertDialog(
            title: const Text('Fechar Inventário'),
            content: const Text(
              'Tem certeza que deseja fechar o inventário?\n\n'
              'Após o fechamento, não será possível realizar novas contagens.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              FilledButton(
                onPressed: () async {
                  Navigator.pop(context);

                  final inventoryProvider = context.read<InventoryProvider>();
                  final authProvider = context.read<AuthProvider>();

                  final success = await inventoryProvider.closeInventory(
                    userId: authProvider.currentUser!.id,
                    isSupervisor: authProvider.isSupervisor,
                  );

                  if (success && mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Inventário fechado com sucesso!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                },
                child: const Text('Fechar'),
              ),
            ],
          ),
    );
  }

  /// Formata data para exibição
  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} às ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

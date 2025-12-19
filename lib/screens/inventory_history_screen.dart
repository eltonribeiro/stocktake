/// ============================================================================
/// EasyStocktake - Tela de Histórico de Inventários
/// ============================================================================
/// Esta tela exibe o histórico de inventários anteriores, permitindo
/// visualizar detalhes e exportar relatórios.
/// ============================================================================
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/providers.dart';

/// Tela de histórico de inventários
class InventoryHistoryScreen extends StatefulWidget {
  const InventoryHistoryScreen({super.key});

  @override
  State<InventoryHistoryScreen> createState() => _InventoryHistoryScreenState();
}

class _InventoryHistoryScreenState extends State<InventoryHistoryScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Histórico de Inventários')),
      body: Consumer<InventoryProvider>(
        builder: (context, inventoryProvider, child) {
          final inventories = inventoryProvider.inventories;

          if (inventories.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            onRefresh: () async {
              await inventoryProvider.initialize();
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: inventories.length,
              itemBuilder: (context, index) {
                final inventory = inventories[index];
                return _buildInventoryCard(inventory, inventoryProvider);
              },
            ),
          );
        },
      ),
    );
  }

  /// Estado vazio
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.history, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Nenhum inventário encontrado',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Crie um novo inventário para começar.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  /// Card de inventário
  Widget _buildInventoryCard(
    Inventory inventory,
    InventoryProvider inventoryProvider,
  ) {
    Color statusColor;
    IconData statusIcon;

    switch (inventory.status) {
      case InventoryStatus.open:
        statusColor = Colors.green;
        statusIcon = Icons.lock_open;
        break;
      case InventoryStatus.closed:
        statusColor = Colors.orange;
        statusIcon = Icons.lock;
        break;
      case InventoryStatus.exported:
        statusColor = Colors.blue;
        statusIcon = Icons.check_circle;
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showInventoryDetails(inventory, inventoryProvider),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Cabeçalho
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(statusIcon, color: statusColor, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          inventory.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            inventory.status.displayName,
                            style: TextStyle(
                              color: statusColor,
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

              const SizedBox(height: 16),

              // Estatísticas
              Row(
                children: [
                  _buildStatItem(
                    Icons.inventory_2,
                    '${inventory.totalProducts}',
                    'Produtos',
                  ),
                  _buildStatItem(
                    Icons.check,
                    '${inventory.countedProducts}',
                    'Contados',
                  ),
                  _buildStatItem(
                    Icons.warning,
                    '${inventory.divergences}',
                    'Divergências',
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Datas
              Row(
                children: [
                  Icon(Icons.calendar_today, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 4),
                  Text(
                    'Aberto: ${_formatDate(inventory.openedAt)}',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                  ),
                  if (inventory.closedAt != null) ...[
                    const SizedBox(width: 16),
                    Icon(Icons.lock, size: 14, color: Colors.grey[600]),
                    const SizedBox(width: 4),
                    Text(
                      'Fechado: ${_formatDate(inventory.closedAt!)}',
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Item de estatística
  Widget _buildStatItem(IconData icon, String value, String label) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(
                label,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: Colors.grey[600]),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Mostra detalhes do inventário
  void _showInventoryDetails(
    Inventory inventory,
    InventoryProvider inventoryProvider,
  ) {
    final authProvider = context.read<AuthProvider>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder:
          (context) => DraggableScrollableSheet(
            initialChildSize: 0.5,
            minChildSize: 0.3,
            maxChildSize: 0.8,
            expand: false,
            builder: (context, scrollController) {
              return SingleChildScrollView(
                controller: scrollController,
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
                      inventory.name,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Status
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusColor(
                          inventory.status,
                        ).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        inventory.status.displayName,
                        style: TextStyle(
                          color: _getStatusColor(inventory.status),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Informações
                    _buildInfoRow(
                      'Data de Abertura',
                      _formatDateTime(inventory.openedAt),
                    ),
                    if (inventory.closedAt != null)
                      _buildInfoRow(
                        'Data de Fechamento',
                        _formatDateTime(inventory.closedAt!),
                      ),
                    _buildInfoRow(
                      'Total de Produtos',
                      inventory.totalProducts.toString(),
                    ),
                    _buildInfoRow(
                      'Produtos Contados',
                      inventory.countedProducts.toString(),
                    ),
                    _buildInfoRow(
                      'Divergências',
                      inventory.divergences.toString(),
                    ),
                    _buildInfoRow(
                      'Progresso',
                      '${inventory.progressPercentage.toStringAsFixed(1)}%',
                    ),

                    if (inventory.notes != null &&
                        inventory.notes!.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Observações',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(inventory.notes!),
                    ],

                    const SizedBox(height: 24),

                    // Ações
                    if (inventory.isClosed || inventory.isExported) ...[
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: () async {
                            Navigator.pop(context);
                            final result = await inventoryProvider.exportReport(
                              inventory.id,
                            );
                            if (result.success && mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Relatório exportado: ${result.fileName}',
                                  ),
                                  backgroundColor: Colors.green,
                                  action: SnackBarAction(
                                    label: 'Compartilhar',
                                    textColor: Colors.white,
                                    onPressed: () {
                                      inventoryProvider.shareFile(
                                        result.filePath!,
                                      );
                                    },
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.download),
                          label: const Text('Exportar Relatório'),
                        ),
                      ),

                      const SizedBox(height: 12),

                      // Reabrir inventário (apenas supervisores)
                      if (authProvider.isSupervisor && inventory.isClosed)
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              Navigator.pop(context);
                              final success = await inventoryProvider
                                  .reopenInventory(
                                    inventoryId: inventory.id,
                                    userId: authProvider.currentUser!.id,
                                    isSupervisor: true,
                                  );
                              if (success && mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Inventário reaberto com sucesso!',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.lock_open),
                            label: const Text('Reabrir Inventário'),
                          ),
                        ),
                    ],
                  ],
                ),
              );
            },
          ),
    );
  }

  /// Linha de informação
  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey[600])),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  /// Retorna a cor do status
  Color _getStatusColor(InventoryStatus status) {
    switch (status) {
      case InventoryStatus.open:
        return Colors.green;
      case InventoryStatus.closed:
        return Colors.orange;
      case InventoryStatus.exported:
        return Colors.blue;
    }
  }

  /// Formata data
  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  /// Formata data/hora
  String _formatDateTime(DateTime date) {
    return '${_formatDate(date)} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

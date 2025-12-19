/// ============================================================================
/// EasyStocktake - Tela de Divergências
/// ============================================================================
/// Esta tela exibe os produtos com divergências pendentes de resolução.
/// Permite que operadores e supervisores realizem as contagens necessárias.
/// ============================================================================
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/providers.dart';

/// Tela de divergências
class DivergencesScreen extends StatefulWidget {
  const DivergencesScreen({super.key});

  @override
  State<DivergencesScreen> createState() => _DivergencesScreenState();
}

class _DivergencesScreenState extends State<DivergencesScreen> {
  // Lista de divergências
  List<ProductCountSummary> _divergences = [];

  // Estado
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDivergences();
  }

  Future<void> _loadDivergences() async {
    setState(() => _isLoading = true);

    final inventoryProvider = context.read<InventoryProvider>();
    final countProvider = context.read<CountProvider>();

    if (!inventoryProvider.hasOpenInventory) {
      setState(() => _isLoading = false);
      return;
    }

    await countProvider.loadDivergentProducts(
      inventoryProvider.currentInventory!.id,
    );

    _divergences = countProvider.divergentProducts;

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Divergências'),
        actions: [
          // Contador
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Center(
              child: Text(
                '${_divergences.length} itens',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
        ],
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _divergences.isEmpty
              ? _buildEmptyState()
              : _buildDivergenceList(),
    );
  }

  /// Estado vazio
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, size: 64, color: Colors.green[400]),
          const SizedBox(height: 16),
          Text(
            'Nenhuma divergência pendente!',
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            'Todas as divergências foram resolvidas.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: Colors.grey[500]),
          ),
        ],
      ),
    );
  }

  /// Lista de divergências
  Widget _buildDivergenceList() {
    return RefreshIndicator(
      onRefresh: _loadDivergences,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _divergences.length,
        itemBuilder: (context, index) {
          final summary = _divergences[index];
          return _buildDivergenceCard(summary);
        },
      ),
    );
  }

  /// Card de divergência
  Widget _buildDivergenceCard(ProductCountSummary summary) {
    final nextCount = summary.nextCountNumber;
    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (nextCount) {
      case CountNumber.second:
        statusColor = Colors.orange;
        statusText = 'Aguardando 2ª Contagem';
        statusIcon = Icons.replay;
        break;
      case CountNumber.third:
        statusColor = Colors.purple;
        statusText = 'Aguardando 3ª Contagem (Supervisor)';
        statusIcon = Icons.supervisor_account;
        break;
      default:
        statusColor = Colors.grey;
        statusText = 'Status desconhecido';
        statusIcon = Icons.help;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _showDivergenceDetails(summary),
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
                          summary.description,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'SKU: ${summary.sku} • ${summary.location}',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Status
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber, color: statusColor, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Resumo das contagens
              Row(
                children: [
                  _buildCountBadge(
                    '1ª',
                    summary.firstCount?.countedQuantity.toString() ?? '-',
                    Colors.blue,
                  ),
                  const SizedBox(width: 8),
                  _buildCountBadge(
                    '2ª',
                    summary.secondCount?.countedQuantity.toString() ?? '-',
                    Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  _buildCountBadge(
                    '3ª',
                    summary.thirdCount?.countedQuantity.toString() ?? '-',
                    Colors.purple,
                  ),
                  const SizedBox(width: 8),
                  _buildCountBadge(
                    'Teórica',
                    summary.theoreticalQuantity.toString(),
                    Colors.grey,
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Botão de ação
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => _navigateToCount(summary),
                  icon: const Icon(Icons.qr_code_scanner),
                  label: Text(
                    'Realizar ${nextCount?.displayName ?? 'Contagem'}',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Badge de contagem
  Widget _buildCountBadge(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  /// Mostra detalhes da divergência
  void _showDivergenceDetails(ProductCountSummary summary) {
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
                      'Detalhes da Divergência',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Informações do produto
                    _buildDetailSection('Produto', [
                      _buildDetailRow('SKU', summary.sku),
                      _buildDetailRow('EAN', summary.ean),
                      _buildDetailRow('Descrição', summary.description),
                      _buildDetailRow('Local', summary.location),
                      _buildDetailRow(
                        'Qtd. Teórica',
                        summary.theoreticalQuantity.toString(),
                      ),
                    ]),

                    const SizedBox(height: 16),

                    // Histórico de contagens
                    _buildDetailSection('Histórico de Contagens', [
                      if (summary.firstCount != null)
                        _buildCountDetail(summary.firstCount!, '1ª Contagem'),
                      if (summary.secondCount != null)
                        _buildCountDetail(summary.secondCount!, '2ª Contagem'),
                      if (summary.thirdCount != null)
                        _buildCountDetail(summary.thirdCount!, '3ª Contagem'),
                    ]),

                    const SizedBox(height: 24),

                    // Ação
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          _navigateToCount(summary);
                        },
                        icon: const Icon(Icons.qr_code_scanner),
                        label: Text(
                          'Realizar ${summary.nextCountNumber?.displayName ?? 'Contagem'}',
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
    );
  }

  /// Seção de detalhes
  Widget _buildDetailSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(children: children),
          ),
        ),
      ],
    );
  }

  /// Linha de detalhe
  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  /// Detalhe de uma contagem
  Widget _buildCountDetail(Count count, String title) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _getCountColor(count.countNumber).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: _getCountColor(count.countNumber),
            ),
          ),
          const SizedBox(height: 4),
          Text('Quantidade: ${count.countedQuantity}'),
          Text('Operador: ${count.userName}'),
          Text('Data: ${_formatDateTime(count.countedAt)}'),
        ],
      ),
    );
  }

  /// Navega para tela de contagem
  void _navigateToCount(ProductCountSummary summary) {
    // Seleciona o produto no provider
    final product = Product(
      id: summary.productId,
      sku: summary.sku,
      ean: summary.ean,
      description: summary.description,
      location: summary.location,
      theoreticalQuantity: summary.theoreticalQuantity,
      inventoryId: context.read<InventoryProvider>().currentInventory!.id,
    );

    context.read<CountProvider>().selectProduct(product);
    context.push('/count');
  }

  /// Retorna a cor baseada no número da contagem
  Color _getCountColor(CountNumber countNumber) {
    switch (countNumber) {
      case CountNumber.first:
        return Colors.blue;
      case CountNumber.second:
        return Colors.orange;
      case CountNumber.third:
        return Colors.purple;
    }
  }

  /// Formata data/hora
  String _formatDateTime(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

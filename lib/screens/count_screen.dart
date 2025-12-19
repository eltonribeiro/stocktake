/// ============================================================================
/// EasyStocktake - Tela de Contagem
/// ============================================================================
/// Esta tela implementa o fluxo de contagem de produtos com leitura
/// de código de barras. O usuário seleciona o local, escaneia o EAN
/// do produto e informa a quantidade contada.
/// ============================================================================
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_barcode_scanner/flutter_barcode_scanner.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../providers/providers.dart';

/// Tela de contagem de produtos
class CountScreen extends StatefulWidget {
  const CountScreen({super.key});

  @override
  State<CountScreen> createState() => _CountScreenState();
}

class _CountScreenState extends State<CountScreen> {
  // Controladores
  final _eanController = TextEditingController();
  final _quantityController = TextEditingController();
  final _notesController = TextEditingController();
  final _quantityFocusNode = FocusNode();

  // Estado
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _loadLocations();
  }

  @override
  void dispose() {
    _eanController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    _quantityFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadLocations() async {
    final inventoryProvider = context.read<InventoryProvider>();
    if (inventoryProvider.hasOpenInventory) {
      final countProvider = context.read<CountProvider>();
      await countProvider.loadLocations(inventoryProvider.currentInventory!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nova Contagem'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            // Limpa seleção ao sair
            context.read<CountProvider>().clearSelection();
            context.pop();
          },
        ),
      ),
      body: Consumer3<CountProvider, InventoryProvider, AuthProvider>(
        builder: (
          context,
          countProvider,
          inventoryProvider,
          authProvider,
          child,
        ) {
          if (!inventoryProvider.hasOpenInventory) {
            return const Center(child: Text('Nenhum inventário aberto'));
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Seletor de local
                _buildLocationSelector(countProvider, inventoryProvider),

                const SizedBox(height: 16),

                // Campo de EAN
                _buildEanField(countProvider, inventoryProvider),

                const SizedBox(height: 16),

                // Informações do produto (se selecionado)
                if (countProvider.hasSelectedProduct)
                  _buildProductInfo(
                    countProvider,
                    authProvider,
                    inventoryProvider,
                  ),

                // Mensagens de erro/sucesso
                if (countProvider.errorMessage != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: Colors.red.shade100,
                    child: ListTile(
                      leading: const Icon(Icons.error, color: Colors.red),
                      title: Text(countProvider.errorMessage!),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => countProvider.clearMessages(),
                      ),
                    ),
                  ),
                ],

                if (countProvider.successMessage != null) ...[
                  const SizedBox(height: 16),
                  Card(
                    color: Colors.green.shade100,
                    child: ListTile(
                      leading: const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                      ),
                      title: Text(countProvider.successMessage!),
                      trailing: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => countProvider.clearMessages(),
                      ),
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

  /// Seletor de local
  Widget _buildLocationSelector(
    CountProvider countProvider,
    InventoryProvider inventoryProvider,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.location_on,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Local de Contagem',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: countProvider.selectedLocation,
                    decoration: const InputDecoration(
                      hintText: 'Selecione o local',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Todos os locais'),
                      ),
                      ...countProvider.locations.map((location) {
                        return DropdownMenuItem(
                          value: location,
                          child: Text(location),
                        );
                      }),
                    ],
                    onChanged: (value) {
                      countProvider.selectLocation(value);
                    },
                  ),
                ),

                const SizedBox(width: 8),

                // Botão para escanear local
                IconButton.filled(
                  onPressed:
                      () => _scanLocation(countProvider, inventoryProvider),
                  icon: const Icon(Icons.qr_code_scanner),
                  tooltip: 'Escanear local',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Campo de EAN
  Widget _buildEanField(
    CountProvider countProvider,
    InventoryProvider inventoryProvider,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.qr_code,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Código de Barras (EAN)',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _eanController,
                    decoration: const InputDecoration(
                      hintText: 'Digite ou escaneie o EAN',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onSubmitted: (value) {
                      if (value.isNotEmpty) {
                        _searchProduct(countProvider, inventoryProvider);
                      }
                    },
                  ),
                ),

                const SizedBox(width: 8),

                // Botão para escanear EAN
                IconButton.filled(
                  onPressed:
                      _isScanning
                          ? null
                          : () => _scanEan(countProvider, inventoryProvider),
                  icon:
                      _isScanning
                          ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                          : const Icon(Icons.qr_code_scanner),
                  tooltip: 'Escanear código',
                ),

                const SizedBox(width: 8),

                // Botão para buscar
                IconButton.filled(
                  onPressed:
                      () => _searchProduct(countProvider, inventoryProvider),
                  icon: const Icon(Icons.search),
                  tooltip: 'Buscar',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Informações do produto selecionado
  Widget _buildProductInfo(
    CountProvider countProvider,
    AuthProvider authProvider,
    InventoryProvider inventoryProvider,
  ) {
    final product = countProvider.selectedProduct!;
    final summary = countProvider.productSummary;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabeçalho do produto
            Row(
              children: [
                Icon(
                  Icons.inventory_2,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Produto Encontrado',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Detalhes do produto
            _buildInfoRow('SKU', product.sku),
            _buildInfoRow('EAN', product.ean),
            _buildInfoRow('Descrição', product.description),
            _buildInfoRow('Local', product.location),
            _buildInfoRow(
              'Qtd. Teórica',
              product.theoreticalQuantity.toString(),
            ),

            const Divider(height: 24),

            // Histórico de contagens
            if (summary != null && summary.counts.isNotEmpty) ...[
              Text(
                'Histórico de Contagens',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              ...summary.counts.map((count) => _buildCountHistoryItem(count)),
              const Divider(height: 24),
            ],

            // Status da contagem
            if (summary != null) _buildCountStatus(summary),

            const SizedBox(height: 16),

            // Formulário de contagem
            _buildCountForm(
              countProvider,
              authProvider,
              inventoryProvider,
              summary,
            ),
          ],
        ),
      ),
    );
  }

  /// Linha de informação
  Widget _buildInfoRow(String label, String value) {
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

  /// Item do histórico de contagens
  Widget _buildCountHistoryItem(Count count) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: _getCountColor(count.countNumber),
            child: Text(
              count.countNumber.value.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Qtd: ${count.countedQuantity}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  '${count.userName} - ${_formatDateTime(count.countedAt)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Status da contagem
  Widget _buildCountStatus(ProductCountSummary summary) {
    Color statusColor;
    IconData statusIcon;

    if (summary.isComplete) {
      if (summary.hasDivergence) {
        statusColor = Colors.orange;
        statusIcon = Icons.warning;
      } else {
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
      }
    } else {
      statusColor = Colors.blue;
      statusIcon = Icons.pending;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(statusIcon, color: statusColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary.statusText,
                  style: TextStyle(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (summary.isComplete && summary.finalQuantity != null)
                  Text(
                    'Quantidade final: ${summary.finalQuantity}',
                    style: TextStyle(color: statusColor),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Formulário de contagem
  Widget _buildCountForm(
    CountProvider countProvider,
    AuthProvider authProvider,
    InventoryProvider inventoryProvider,
    ProductCountSummary? summary,
  ) {
    // Verifica se pode contar
    final nextCount = summary?.nextCountNumber;
    if (nextCount == null) {
      return const SizedBox();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Registrar ${nextCount.displayName}',
          style: Theme.of(
            context,
          ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),

        // Campo de quantidade
        TextField(
          controller: _quantityController,
          focusNode: _quantityFocusNode,
          decoration: const InputDecoration(
            labelText: 'Quantidade Contada',
            hintText: 'Digite a quantidade',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.numbers),
          ),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
          ],
          autofocus: true,
        ),

        const SizedBox(height: 12),

        // Campo de observações
        TextField(
          controller: _notesController,
          decoration: const InputDecoration(
            labelText: 'Observações (opcional)',
            hintText: 'Digite observações',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.note),
          ),
          maxLines: 2,
        ),

        const SizedBox(height: 16),

        // Botão de registrar
        SizedBox(
          width: double.infinity,
          height: 48,
          child: FilledButton.icon(
            onPressed:
                countProvider.isLoading
                    ? null
                    : () => _registerCount(
                      countProvider,
                      authProvider,
                      inventoryProvider,
                    ),
            icon:
                countProvider.isLoading
                    ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                    : const Icon(Icons.check),
            label: Text(
              countProvider.isLoading ? 'Registrando...' : 'Registrar Contagem',
            ),
          ),
        ),
      ],
    );
  }

  /// Escaneia local via código de barras
  Future<void> _scanLocation(
    CountProvider countProvider,
    InventoryProvider inventoryProvider,
  ) async {
    try {
      final barcode = await FlutterBarcodeScanner.scanBarcode(
        '#ff6666',
        'Cancelar',
        true,
        ScanMode.BARCODE,
      );

      if (barcode != '-1' && mounted) {
        // Verifica se o local existe
        if (countProvider.locations.contains(barcode)) {
          countProvider.selectLocation(barcode);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Local não encontrado: $barcode'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao escanear: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Escaneia EAN via código de barras
  Future<void> _scanEan(
    CountProvider countProvider,
    InventoryProvider inventoryProvider,
  ) async {
    setState(() => _isScanning = true);

    try {
      final barcode = await FlutterBarcodeScanner.scanBarcode(
        '#ff6666',
        'Cancelar',
        true,
        ScanMode.BARCODE,
      );

      if (barcode != '-1' && mounted) {
        _eanController.text = barcode;
        await _searchProduct(countProvider, inventoryProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao escanear: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isScanning = false);
      }
    }
  }

  /// Busca produto pelo EAN
  Future<void> _searchProduct(
    CountProvider countProvider,
    InventoryProvider inventoryProvider,
  ) async {
    final ean = _eanController.text.trim();
    if (ean.isEmpty) return;

    final found = await countProvider.findProductByEan(
      ean,
      inventoryProvider.currentInventory!.id,
    );

    if (found && mounted) {
      _quantityFocusNode.requestFocus();
    }
  }

  /// Registra a contagem
  Future<void> _registerCount(
    CountProvider countProvider,
    AuthProvider authProvider,
    InventoryProvider inventoryProvider,
  ) async {
    final quantityText = _quantityController.text.trim();
    if (quantityText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Informe a quantidade contada'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final quantity = double.tryParse(quantityText);
    if (quantity == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Quantidade inválida'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Valida se o usuário pode contar
    final canCount = await countProvider.validateCount(
      authProvider.currentUser!,
      inventoryProvider.currentInventory!.id,
    );

    if (!canCount) {
      return;
    }

    // Registra a contagem
    final result = await countProvider.registerCount(
      inventoryId: inventoryProvider.currentInventory!.id,
      countedQuantity: quantity,
      user: authProvider.currentUser!,
      notes:
          _notesController.text.trim().isNotEmpty
              ? _notesController.text.trim()
              : null,
    );

    if (result.success && mounted) {
      // Limpa campos para próxima contagem
      _quantityController.clear();
      _notesController.clear();
      _eanController.clear();

      // Atualiza estatísticas
      await inventoryProvider.refreshStats();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Contagem registrada com sucesso!'),
          backgroundColor: Colors.green,
        ),
      );

      // Limpa seleção para próxima contagem
      countProvider.clearSelection();
    }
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
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}

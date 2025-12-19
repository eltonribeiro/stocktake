/// ============================================================================
/// EasyStocktake - Widget ProductCard
/// ============================================================================
/// Card que exibe informações de um produto de forma compacta.
/// ============================================================================
library;

import 'package:flutter/material.dart';
import '../models/models.dart';

/// Card de exibição de produto
class ProductCard extends StatelessWidget {
  /// Produto a ser exibido
  final Product product;

  /// Contagem mais recente (opcional)
  final Count? lastCount;

  /// Callback ao tocar no card
  final VoidCallback? onTap;

  /// Se o produto tem divergência
  final bool hasDivergence;

  const ProductCard({
    super.key,
    required this.product,
    this.lastCount,
    this.onTap,
    this.hasDivergence = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 1,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Indicador de status
              Container(
                width: 4,
                height: 60,
                decoration: BoxDecoration(
                  color: _getStatusColor(theme),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),

              // Informações do produto
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // SKU e localização
                    Row(
                      children: [
                        Text(
                          product.sku,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            product.location,
                            style: theme.textTheme.labelSmall,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),

                    // Descrição
                    Text(
                      product.description,
                      style: theme.textTheme.bodyMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),

                    // EAN e quantidades
                    Row(
                      children: [
                        // EAN
                        Icon(
                          Icons.qr_code,
                          size: 14,
                          color: theme.colorScheme.outline,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          product.ean,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                        const Spacer(),

                        // Quantidade teórica
                        Text(
                          'Teórico: ${product.theoreticalQuantity}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),

                        // Quantidade contada
                        if (lastCount != null) ...[
                          const SizedBox(width: 12),
                          Text(
                            'Contado: ${lastCount!.countedQuantity}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: _getStatusColor(theme),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              // Ícone de navegação
              if (onTap != null) ...[
                const SizedBox(width: 8),
                Icon(Icons.chevron_right, color: theme.colorScheme.outline),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(ThemeData theme) {
    if (hasDivergence) {
      return Colors.orange;
    }
    if (lastCount == null) {
      return theme.colorScheme.outline;
    }
    if (lastCount!.countedQuantity == product.theoreticalQuantity) {
      return Colors.green;
    }
    return Colors.red;
  }
}

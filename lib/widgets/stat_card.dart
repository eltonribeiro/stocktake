/// ============================================================================
/// EasyStocktake - Widget StatCard
/// ============================================================================
/// Card de estatísticas reutilizável para exibir métricas do inventário.
/// ============================================================================
library;

import 'package:flutter/material.dart';

/// Card que exibe uma estatística com ícone, valor e título
class StatCard extends StatelessWidget {
  /// Título da estatística
  final String title;

  /// Valor a ser exibido
  final String value;

  /// Ícone representativo
  final IconData icon;

  /// Cor do ícone e destaque
  final Color color;

  /// Callback ao tocar no card (opcional)
  final VoidCallback? onTap;

  const StatCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      elevation: 2,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Ícone com fundo colorido
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 32, color: color),
              ),
              const SizedBox(height: 12),

              // Valor
              Text(
                value,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),

              // Título
              Text(
                title,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

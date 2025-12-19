/// ============================================================================
/// EasyStocktake - Widget EmptyState
/// ============================================================================
/// Widget que exibe um estado vazio quando não há dados para mostrar.
/// ============================================================================
library;

import 'package:flutter/material.dart';

/// Widget para exibir estado vazio com ícone, mensagem e ação opcional
class EmptyState extends StatelessWidget {
  /// Ícone a ser exibido
  final IconData icon;

  /// Título principal
  final String title;

  /// Descrição adicional
  final String? description;

  /// Texto do botão de ação
  final String? actionText;

  /// Callback do botão de ação
  final VoidCallback? onAction;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.description,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Ícone grande
            Icon(icon, size: 80, color: theme.colorScheme.outline),
            const SizedBox(height: 24),

            // Título
            Text(
              title,
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),

            // Descrição
            if (description != null) ...[
              const SizedBox(height: 8),
              Text(
                description!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.outline,
                ),
                textAlign: TextAlign.center,
              ),
            ],

            // Botão de ação
            if (actionText != null && onAction != null) ...[
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add),
                label: Text(actionText!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

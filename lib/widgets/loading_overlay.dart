/// ============================================================================
/// EasyStocktake - Widget LoadingOverlay
/// ============================================================================
/// Overlay de carregamento que pode ser exibido sobre o conteúdo
/// enquanto operações assíncronas estão em andamento.
/// ============================================================================
library;

import 'package:flutter/material.dart';

/// Overlay que exibe um indicador de carregamento sobre o conteúdo
class LoadingOverlay extends StatelessWidget {
  /// Widget filho sobre o qual o overlay será exibido
  final Widget child;

  /// Se true, exibe o overlay de carregamento
  final bool isLoading;

  /// Mensagem opcional a ser exibida durante o carregamento
  final String? message;

  const LoadingOverlay({
    super.key,
    required this.child,
    required this.isLoading,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Conteúdo principal
        child,

        // Overlay de carregamento
        if (isLoading)
          Container(
            color: Colors.black.withOpacity(0.5),
            child: Center(
              child: Card(
                margin: const EdgeInsets.all(32),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      if (message != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          message!,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

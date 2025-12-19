/// ============================================================================
/// EasyStocktake - Widget ConfirmDialog
/// ============================================================================
/// Dialog de confirmação reutilizável para ações que requerem
/// confirmação do usuário.
/// ============================================================================
library;

import 'package:flutter/material.dart';

/// Dialog de confirmação personalizável
class ConfirmDialog extends StatelessWidget {
  /// Título do dialog
  final String title;

  /// Mensagem de confirmação
  final String message;

  /// Texto do botão de confirmação
  final String confirmText;

  /// Texto do botão de cancelamento
  final String cancelText;

  /// Cor do botão de confirmação
  final Color? confirmColor;

  /// Ícone do dialog (opcional)
  final IconData? icon;

  /// Cor do ícone
  final Color? iconColor;

  const ConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmText = 'Confirmar',
    this.cancelText = 'Cancelar',
    this.confirmColor,
    this.icon,
    this.iconColor,
  });

  /// Exibe o dialog e retorna true se confirmado, false se cancelado
  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String message,
    String confirmText = 'Confirmar',
    String cancelText = 'Cancelar',
    Color? confirmColor,
    IconData? icon,
    Color? iconColor,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => ConfirmDialog(
            title: title,
            message: message,
            confirmText: confirmText,
            cancelText: cancelText,
            confirmColor: confirmColor,
            icon: icon,
            iconColor: iconColor,
          ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, color: iconColor ?? theme.colorScheme.primary),
            const SizedBox(width: 12),
          ],
          Expanded(child: Text(title)),
        ],
      ),
      content: Text(message),
      actions: [
        // Botão Cancelar
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancelText),
        ),

        // Botão Confirmar
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style:
              confirmColor != null
                  ? ElevatedButton.styleFrom(backgroundColor: confirmColor)
                  : null,
          child: Text(confirmText),
        ),
      ],
    );
  }
}

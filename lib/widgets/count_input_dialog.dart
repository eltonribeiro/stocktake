/// ============================================================================
/// EasyStocktake - Widget CountInputDialog
/// ============================================================================
/// Dialog para entrada de quantidade durante a contagem.
/// ============================================================================
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Dialog para entrada de quantidade com teclado numérico
class CountInputDialog extends StatefulWidget {
  /// Título do dialog
  final String title;

  /// Descrição do produto
  final String productDescription;

  /// Quantidade inicial (para edição)
  final int? initialQuantity;

  const CountInputDialog({
    super.key,
    required this.title,
    required this.productDescription,
    this.initialQuantity,
  });

  /// Exibe o dialog e retorna a quantidade inserida ou null se cancelado
  static Future<int?> show({
    required BuildContext context,
    required String title,
    required String productDescription,
    int? initialQuantity,
  }) async {
    return showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder:
          (context) => CountInputDialog(
            title: title,
            productDescription: productDescription,
            initialQuantity: initialQuantity,
          ),
    );
  }

  @override
  State<CountInputDialog> createState() => _CountInputDialogState();
}

class _CountInputDialogState extends State<CountInputDialog> {
  late TextEditingController _controller;
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.initialQuantity?.toString() ?? '',
    );

    // Auto-focus no campo
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _confirm() {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Digite uma quantidade válida')),
      );
      return;
    }

    final quantity = int.tryParse(text);
    if (quantity == null || quantity < 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Quantidade inválida')));
      return;
    }

    Navigator.of(context).pop(quantity);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Descrição do produto
          Text(
            widget.productDescription,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),

          // Campo de quantidade
          TextField(
            controller: _controller,
            focusNode: _focusNode,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Quantidade',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.inventory_2),
            ),
            onSubmitted: (_) => _confirm(),
          ),
          const SizedBox(height: 16),

          // Botões de atalho
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                [0, 1, 5, 10, 50, 100].map((qty) {
                  return ActionChip(
                    label: Text(qty.toString()),
                    onPressed: () {
                      _controller.text = qty.toString();
                      _controller.selection = TextSelection(
                        baseOffset: 0,
                        extentOffset: _controller.text.length,
                      );
                    },
                  );
                }).toList(),
          ),
        ],
      ),
      actions: [
        // Botão Cancelar
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),

        // Botão Confirmar
        ElevatedButton.icon(
          onPressed: _confirm,
          icon: const Icon(Icons.check),
          label: const Text('Confirmar'),
        ),
      ],
    );
  }
}

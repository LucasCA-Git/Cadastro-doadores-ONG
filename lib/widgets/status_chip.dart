import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Etiqueta colorida de status (doação, evento, envio).
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.texto, required this.cor});

  final String texto;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: cor.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        texto,
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: cor),
      ),
    );
  }
}

/// Mensagem centralizada para listas vazias ou com erro, com "tentar de novo".
class EstadoLista extends StatelessWidget {
  const EstadoLista({
    super.key,
    required this.mensagem,
    this.erro = false,
    this.onTentarNovamente,
  });

  final String mensagem;
  final bool erro;
  final VoidCallback? onTentarNovamente;

  @override
  Widget build(BuildContext context) {
    return ListView(
      // ListView para continuar funcionando dentro de RefreshIndicator.
      padding: const EdgeInsets.all(32),
      children: [
        Icon(
          erro ? Icons.cloud_off : Icons.inbox_outlined,
          size: 48,
          color: erro ? AppColors.danger : AppColors.textMuted,
        ),
        const SizedBox(height: 12),
        Text(mensagem, textAlign: TextAlign.center),
        if (onTentarNovamente != null) ...[
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: onTentarNovamente,
              child: const Text('Tentar novamente'),
            ),
          ),
        ],
      ],
    );
  }
}

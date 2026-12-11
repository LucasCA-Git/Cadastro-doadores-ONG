import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme/app_colors.dart';
import 'doador.dart';

enum StatusLembrete {
  aguardandoAprovacao('AGUARDANDO_APROVACAO', 'Aguardando aprovação', Colors.orange),
  aprovado('APROVADO', 'Aprovado (na fila)', Colors.blue),
  enviado('ENVIADO', 'Enviado', AppColors.success),
  entregue('ENTREGUE', 'Entregue', AppColors.success),
  lido('LIDO', 'Lido', AppColors.success),
  falhou('FALHOU', 'Falhou', AppColors.danger),
  ignorado('IGNORADO', 'Ignorado', Colors.blueGrey);

  const StatusLembrete(this.api, this.label, this.cor);

  final String api;
  final String label;
  final Color cor;

  static StatusLembrete fromApi(String? v) => StatusLembrete.values.firstWhere(
        (s) => s.api == v,
        orElse: () => StatusLembrete.aguardandoAprovacao,
      );
}

/// Lembrete de doação recorrente gerado pela automação.
class Lembrete {
  Lembrete({
    required this.id,
    required this.doadorId,
    required this.nomeDoador,
    required this.telefone,
    required this.frequencia,
    required this.dataPrevista,
    required this.status,
    required this.doadorAutomatico,
    this.erro,
    this.enviadoEm,
  });

  final String id;
  final String doadorId;
  final String nomeDoador;
  final String telefone;
  final FrequenciaDoacao frequencia;
  final DateTime dataPrevista;
  final StatusLembrete status;

  /// O doador já tem envio automático aprovado.
  final bool doadorAutomatico;
  final String? erro;
  final DateTime? enviadoEm;

  factory Lembrete.fromJson(Map<String, dynamic> json) {
    final doador = json['doador'] as Map<String, dynamic>;
    return Lembrete(
      id: json['id'] as String,
      doadorId: doador['id'] as String,
      nomeDoador: doador['nome'] as String,
      telefone: doador['telefone'] as String,
      frequencia: FrequenciaDoacao.fromApi(json['frequencia'] as String?),
      dataPrevista: lerData(json['dataPrevista'])!,
      status: StatusLembrete.fromApi(json['status'] as String?),
      doadorAutomatico: doador['lembreteAutomatico'] as bool? ?? false,
      erro: json['erro'] as String?,
      enviadoEm: lerData(json['enviadoEm']),
    );
  }
}

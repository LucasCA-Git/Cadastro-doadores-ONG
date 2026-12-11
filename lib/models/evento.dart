import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme/app_colors.dart';
import 'doador.dart';

enum StatusEvento {
  rascunho('RASCUNHO', 'Rascunho', Colors.blueGrey),
  enviando('ENVIANDO', 'Enviando', Colors.orange),
  concluido('CONCLUIDO', 'Disparado', AppColors.success),
  cancelado('CANCELADO', 'Cancelado', AppColors.danger);

  const StatusEvento(this.api, this.label, this.cor);

  final String api;
  final String label;
  final Color cor;

  static StatusEvento fromApi(String? v) => StatusEvento.values
      .firstWhere((s) => s.api == v, orElse: () => StatusEvento.rascunho);
}

/// Como o evento se repete para o envio automático.
enum RecorrenciaEvento {
  nenhuma('NENHUMA', 'Sem agendamento (disparo manual)'),
  semanal('SEMANAL', 'Toda semana'),
  anual('ANUAL', 'Todo ano (ex.: Natal)'),
  datas('DATAS', 'Datas específicas');

  const RecorrenciaEvento(this.api, this.label);

  final String api;
  final String label;

  static RecorrenciaEvento fromApi(String? v) => RecorrenciaEvento.values
      .firstWhere((r) => r.api == v, orElse: () => RecorrenciaEvento.nenhuma);
}

const diasDaSemana = [
  'Domingo',
  'Segunda-feira',
  'Terça-feira',
  'Quarta-feira',
  'Quinta-feira',
  'Sexta-feira',
  'Sábado',
];

String _diaMes(DateTime d) {
  final l = d.toLocal();
  return '${l.day.toString().padLeft(2, '0')}/${l.month.toString().padLeft(2, '0')}';
}

class Evento {
  Evento({
    required this.id,
    required this.nome,
    required this.dataEvento,
    required this.mensagem,
    required this.status,
    this.descricao,
    this.whatsappTemplate,
    this.idiomaTemplate = 'pt_BR',
    this.metaValor,
    this.filtroApenasAtivos = true,
    this.filtroTipoDoacao,
    this.filtroFrequencia,
    this.disparadoEm,
    this.imagemUrl,
    this.oracao,
    this.recorrencia = RecorrenciaEvento.nenhuma,
    this.diaSemana,
    this.horaEnvio = '09:00',
    this.datasEnvio = const [],
    this.automacaoAtiva = false,
    this.proximoEnvio,
    this.totalEnvios = 0,
    this.totalDoacoes = 0,
  });

  final String id;
  final String nome;
  final String? descricao;
  final DateTime dataEvento;
  final String mensagem;
  final String? whatsappTemplate;
  final String idiomaTemplate;
  final double? metaValor;
  final StatusEvento status;
  final bool filtroApenasAtivos;
  final TipoDoacao? filtroTipoDoacao;
  final FrequenciaDoacao? filtroFrequencia;
  final DateTime? disparadoEm;

  /// Caminho (/uploads/...) ou URL da imagem enviada no cabeçalho.
  final String? imagemUrl;

  /// Oração enviada antes do pedido.
  final String? oracao;
  final RecorrenciaEvento recorrencia;

  /// 0 = domingo ... 6 = sábado.
  final int? diaSemana;

  /// HH:mm, horário de Brasília.
  final String horaEnvio;
  final List<DateTime> datasEnvio;
  final bool automacaoAtiva;
  final DateTime? proximoEnvio;
  final int totalEnvios;
  final int totalDoacoes;

  /// Texto curto do agendamento, ex.: "Toda semana: Domingo às 09:00".
  String get descricaoAgenda {
    switch (recorrencia) {
      case RecorrenciaEvento.nenhuma:
        return 'Disparo manual';
      case RecorrenciaEvento.semanal:
        final dia = diaSemana == null ? '?' : diasDaSemana[diaSemana!];
        return 'Toda semana: $dia às $horaEnvio';
      case RecorrenciaEvento.anual:
        return 'Todo ano em ${datasEnvio.map(_diaMes).join(', ')} às $horaEnvio';
      case RecorrenciaEvento.datas:
        return 'Em ${datasEnvio.map(formatarData).join(', ')} às $horaEnvio';
    }
  }

  factory Evento.fromJson(Map<String, dynamic> json) {
    final contagem = json['_count'] as Map<String, dynamic>?;
    return Evento(
      id: json['id'] as String,
      nome: json['nome'] as String,
      descricao: json['descricao'] as String?,
      dataEvento: lerData(json['dataEvento']) ?? DateTime.now(),
      mensagem: json['mensagem'] as String? ?? '',
      whatsappTemplate: json['whatsappTemplate'] as String?,
      idiomaTemplate: json['idiomaTemplate'] as String? ?? 'pt_BR',
      metaValor: lerDecimal(json['metaValor']),
      status: StatusEvento.fromApi(json['status'] as String?),
      filtroApenasAtivos: json['filtroApenasAtivos'] as bool? ?? true,
      filtroTipoDoacao: json['filtroTipoDoacao'] == null
          ? null
          : TipoDoacao.fromApi(json['filtroTipoDoacao'] as String),
      filtroFrequencia: json['filtroFrequencia'] == null
          ? null
          : FrequenciaDoacao.fromApi(json['filtroFrequencia'] as String),
      disparadoEm: lerData(json['disparadoEm']),
      imagemUrl: json['imagemUrl'] as String?,
      oracao: json['oracao'] as String?,
      recorrencia: RecorrenciaEvento.fromApi(json['recorrencia'] as String?),
      diaSemana: (json['diaSemana'] as num?)?.toInt(),
      horaEnvio: json['horaEnvio'] as String? ?? '09:00',
      datasEnvio: (json['datasEnvio'] as List? ?? [])
          .map((d) => lerData(d)!)
          .toList(),
      automacaoAtiva: json['automacaoAtiva'] as bool? ?? false,
      proximoEnvio: lerData(json['proximoEnvio']),
      totalEnvios: (contagem?['envios'] as num?)?.toInt() ?? 0,
      totalDoacoes: (contagem?['doacoes'] as num?)?.toInt() ?? 0,
    );
  }
}

/// Prévia de quem vai receber o convite.
class PublicoEvento {
  PublicoEvento({
    required this.total,
    required this.jaEnviados,
    required this.novos,
    required this.semConsentimento,
    required this.amostra,
    required this.previaMensagem,
    required this.modoSimulacao,
    this.imagemUrl,
    this.ocorrencia = 'unica',
  });

  final int total;
  final int jaEnviados;
  final int novos;
  final int semConsentimento;
  final List<String> amostra;
  final String previaMensagem;
  final bool modoSimulacao;
  final String? imagemUrl;

  /// "unica" ou a data (AAAA-MM-DD) do envio recorrente de hoje.
  final String ocorrencia;

  factory PublicoEvento.fromJson(Map<String, dynamic> json) => PublicoEvento(
        total: (json['total'] as num).toInt(),
        jaEnviados: (json['jaEnviados'] as num).toInt(),
        novos: (json['novos'] as num).toInt(),
        semConsentimento: (json['semConsentimento'] as num).toInt(),
        amostra: (json['amostra'] as List)
            .map((d) => (d as Map<String, dynamic>)['nome'] as String)
            .toList(),
        previaMensagem: json['previaMensagem'] as String? ?? '',
        modoSimulacao: json['modoSimulacao'] as bool? ?? false,
        imagemUrl: json['imagemUrl'] as String?,
        ocorrencia: json['ocorrencia'] as String? ?? 'unica',
      );
}

/// Painel do evento: envios por status e arrecadação vinculada.
class ResumoEvento {
  ResumoEvento({
    required this.evento,
    required this.envios,
    required this.quantidadeDoacoes,
    required this.arrecadado,
    this.meta,
    this.percentualMeta,
    this.ocorrencias = const [],
  });

  final Evento evento;
  final Map<String, int> envios;
  final int quantidadeDoacoes;
  final double arrecadado;
  final double? meta;
  final double? percentualMeta;

  /// Histórico de envios por ocorrência: (data AAAA-MM-DD ou "unica", quantidade).
  final List<(String, int)> ocorrencias;

  int get totalEnvios => envios.values.fold(0, (a, b) => a + b);

  factory ResumoEvento.fromJson(Map<String, dynamic> json) {
    final doacoes = json['doacoes'] as Map<String, dynamic>;
    return ResumoEvento(
      evento: Evento.fromJson(json['evento'] as Map<String, dynamic>),
      envios: (json['envios'] as Map<String, dynamic>)
          .map((k, v) => MapEntry(k, (v as num).toInt())),
      quantidadeDoacoes: (doacoes['quantidade'] as num).toInt(),
      arrecadado: lerDecimal(doacoes['arrecadado']) ?? 0,
      meta: lerDecimal(json['meta']),
      percentualMeta: lerDecimal(json['percentualMeta']),
      ocorrencias: (json['ocorrencias'] as List? ?? [])
          .cast<Map<String, dynamic>>()
          .map((o) => (o['ocorrencia'] as String, (o['envios'] as num).toInt()))
          .toList(),
    );
  }
}

class EnvioMensagem {
  EnvioMensagem({
    required this.id,
    required this.nomeDoador,
    required this.telefone,
    required this.status,
    this.ocorrencia = 'unica',
    this.erro,
    this.enviadoEm,
  });

  final String id;
  final String nomeDoador;
  final String telefone;
  final String status;
  final String ocorrencia;
  final String? erro;
  final DateTime? enviadoEm;

  static const rotulos = {
    'PENDENTE': 'Na fila',
    'ENVIADO': 'Enviado',
    'ENTREGUE': 'Entregue',
    'LIDO': 'Lido',
    'FALHOU': 'Falhou',
  };

  String get statusLabel => rotulos[status] ?? status;

  factory EnvioMensagem.fromJson(Map<String, dynamic> json) => EnvioMensagem(
        id: json['id'] as String,
        nomeDoador:
            (json['doador'] as Map<String, dynamic>?)?['nome'] as String? ?? '—',
        telefone: json['telefone'] as String,
        status: json['status'] as String,
        ocorrencia: json['ocorrencia'] as String? ?? 'unica',
        erro: json['erro'] as String?,
        enviadoEm: lerData(json['enviadoEm']),
      );
}

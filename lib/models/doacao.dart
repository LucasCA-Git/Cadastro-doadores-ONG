import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../core/theme/app_colors.dart';
import 'doador.dart';

enum StatusDoacao {
  pendente('PENDENTE', 'Pendente', Colors.orange),
  confirmada('CONFIRMADA', 'Confirmada', AppColors.success),
  cancelada('CANCELADA', 'Cancelada', AppColors.danger);

  const StatusDoacao(this.api, this.label, this.cor);

  final String api;
  final String label;
  final Color cor;

  static StatusDoacao fromApi(String? v) => StatusDoacao.values
      .firstWhere((s) => s.api == v, orElse: () => StatusDoacao.pendente);
}

enum FormaPagamento {
  pix('PIX', 'PIX'),
  dinheiro('DINHEIRO', 'Dinheiro'),
  cartao('CARTAO', 'Cartão'),
  transferencia('TRANSFERENCIA', 'Transferência'),
  boleto('BOLETO', 'Boleto'),
  outro('OUTRO', 'Outro');

  const FormaPagamento(this.api, this.label);

  final String api;
  final String label;

  static FormaPagamento? fromApi(String? v) {
    for (final f in FormaPagamento.values) {
      if (f.api == v) return f;
    }
    return null;
  }
}

/// Referência curta (id + nome) a outra entidade.
class Ref {
  const Ref(this.id, this.nome);

  final String id;
  final String nome;

  static Ref? fromJson(dynamic json) => json is Map<String, dynamic>
      ? Ref(json['id'] as String, json['nome'] as String)
      : null;
}

class Doacao {
  Doacao({
    required this.id,
    required this.doador,
    required this.tipo,
    required this.dataDoacao,
    required this.status,
    this.evento,
    this.valor,
    this.descricaoItens,
    this.formaPagamento,
    this.observacoes,
    this.criadoPor,
    this.confirmadoPor,
    this.confirmadoEm,
    this.motivoCancelamento,
    this.criadoEm,
  });

  final String id;
  final Ref doador;
  final Ref? evento;
  final TipoDoacao tipo;
  final double? valor;
  final String? descricaoItens;
  final FormaPagamento? formaPagamento;
  final DateTime dataDoacao;
  final StatusDoacao status;
  final String? observacoes;
  final Ref? criadoPor;
  final Ref? confirmadoPor;
  final DateTime? confirmadoEm;
  final String? motivoCancelamento;
  final DateTime? criadoEm;

  /// Texto curto para a lista: valor, itens ou tipo.
  String get descricaoCurta {
    if (valor != null) return formatarMoeda(valor);
    if (descricaoItens?.isNotEmpty ?? false) return descricaoItens!;
    return tipo.label;
  }

  factory Doacao.fromJson(Map<String, dynamic> json) => Doacao(
        id: json['id'] as String,
        doador: Ref.fromJson(json['doador']) ??
            Ref(json['doadorId'] as String, '—'),
        evento: Ref.fromJson(json['evento']),
        tipo: TipoDoacao.fromApi(json['tipo'] as String?),
        valor: lerDecimal(json['valor']),
        descricaoItens: json['descricaoItens'] as String?,
        formaPagamento: FormaPagamento.fromApi(json['formaPagamento'] as String?),
        dataDoacao: lerData(json['dataDoacao']) ?? DateTime.now(),
        status: StatusDoacao.fromApi(json['status'] as String?),
        observacoes: json['observacoes'] as String?,
        criadoPor: Ref.fromJson(json['criadoPor']),
        confirmadoPor: Ref.fromJson(json['confirmadoPor']),
        confirmadoEm: lerData(json['confirmadoEm']),
        motivoCancelamento: json['motivoCancelamento'] as String?,
        criadoEm: lerData(json['criadoEm']),
      );
}

/// Linha do histórico de auditoria de uma doação.
class RegistroAuditoria {
  RegistroAuditoria(this.acao, this.usuario, this.quando);

  final String acao;
  final String? usuario;
  final DateTime? quando;

  static const _rotulos = {
    'CRIAR': 'Registrada',
    'CRIAR_CONFIRMADA': 'Registrada já confirmada',
    'ATUALIZAR': 'Editada',
    'CONFIRMAR': 'Confirmada',
    'CANCELAR': 'Cancelada',
  };

  String get acaoLabel => _rotulos[acao] ?? acao;

  factory RegistroAuditoria.fromJson(Map<String, dynamic> json) =>
      RegistroAuditoria(
        json['acao'] as String,
        (json['usuario'] as Map<String, dynamic>?)?['nome'] as String?,
        lerData(json['criadoEm']),
      );
}

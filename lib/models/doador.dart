import '../core/formatters.dart';

/// Tipo de contribuição que o doador oferece.
enum TipoDoacao {
  financeira('FINANCEIRA', 'Financeira'),
  itensBens('ITENS_BENS', 'Itens / Bens'),
  servicosVoluntariado('SERVICOS_VOLUNTARIADO', 'Serviços / Voluntariado');

  const TipoDoacao(this.api, this.label);

  /// Valor usado pela API.
  final String api;
  final String label;

  static TipoDoacao fromApi(String? valor) => TipoDoacao.values.firstWhere(
        (t) => t.api == valor,
        orElse: () => TipoDoacao.financeira,
      );
}

/// Frequência com que a doação costuma acontecer.
enum FrequenciaDoacao {
  unica('UNICA', 'Única'),
  semanal('SEMANAL', 'Semanal'),
  mensal('MENSAL', 'Mensal'),
  trimestral('TRIMESTRAL', 'Trimestral'),
  anual('ANUAL', 'Anual');

  const FrequenciaDoacao(this.api, this.label);

  final String api;
  final String label;

  static FrequenciaDoacao fromApi(String? valor) =>
      FrequenciaDoacao.values.firstWhere(
        (f) => f.api == valor,
        orElse: () => FrequenciaDoacao.unica,
      );
}

/// Representa um doador cadastrado na ONG Santo Angelus.
class Doador {
  final String id;
  String nome;
  String telefone;
  String? email;
  String? endereco;
  TipoDoacao tipoDoacao;
  FrequenciaDoacao frequencia;
  double? valorEstimado;
  bool ativo;
  String? observacoes;
  bool consentimentoWhatsapp;

  /// Admin aprovou o envio automático dos lembretes deste doador.
  final bool lembreteAutomatico;

  /// Próximo lembrete (última doação confirmada + frequência).
  final DateTime? proximoLembrete;

  /// `APP` ou `GOOGLE_FORMS`.
  final String origem;
  final DateTime dataCadastro;

  Doador({
    required this.id,
    required this.nome,
    required this.telefone,
    this.email,
    this.endereco,
    required this.tipoDoacao,
    required this.frequencia,
    this.valorEstimado,
    this.ativo = true,
    this.observacoes,
    this.consentimentoWhatsapp = false,
    this.lembreteAutomatico = false,
    this.proximoLembrete,
    this.origem = 'APP',
    DateTime? dataCadastro,
  }) : dataCadastro = dataCadastro ?? DateTime.now();

  bool get veioDoFormulario =>
      origem == 'GOOGLE_FORMS' || origem == 'FORMULARIO_WEB';

  /// Texto da origem do cadastro, ex.: "via QR code".
  String get origemLabel => switch (origem) {
        'GOOGLE_FORMS' => 'via Google Forms',
        'FORMULARIO_WEB' => 'via QR code (formulário)',
        _ => 'pelo app',
      };

  factory Doador.fromJson(Map<String, dynamic> json) => Doador(
        id: json['id'] as String,
        nome: json['nome'] as String,
        telefone: json['telefone'] as String,
        email: json['email'] as String?,
        endereco: json['endereco'] as String?,
        tipoDoacao: TipoDoacao.fromApi(json['tipoDoacao'] as String?),
        frequencia: FrequenciaDoacao.fromApi(json['frequencia'] as String?),
        valorEstimado: lerDecimal(json['valorEstimado']),
        ativo: json['ativo'] as bool? ?? true,
        observacoes: json['observacoes'] as String?,
        consentimentoWhatsapp: json['consentimentoWhatsapp'] as bool? ?? false,
        lembreteAutomatico: json['lembreteAutomatico'] as bool? ?? false,
        proximoLembrete: lerData(json['proximoLembrete']),
        origem: json['origem'] as String? ?? 'APP',
        dataCadastro: lerData(json['dataCadastro']),
      );

  /// Corpo enviado à API em criação/edição (sem id e campos de sistema).
  Map<String, dynamic> toJson() => {
        'nome': nome,
        'telefone': telefone,
        'email': email,
        'endereco': endereco,
        'tipoDoacao': tipoDoacao.api,
        'frequencia': frequencia.api,
        if (valorEstimado != null) 'valorEstimado': valorEstimado,
        'ativo': ativo,
        'observacoes': observacoes,
        'consentimentoWhatsapp': consentimentoWhatsapp,
      };

  Doador copyWith({
    String? nome,
    String? telefone,
    String? email,
    String? endereco,
    TipoDoacao? tipoDoacao,
    FrequenciaDoacao? frequencia,
    double? valorEstimado,
    bool? ativo,
    String? observacoes,
    bool? consentimentoWhatsapp,
  }) {
    return Doador(
      id: id,
      nome: nome ?? this.nome,
      telefone: telefone ?? this.telefone,
      email: email ?? this.email,
      endereco: endereco ?? this.endereco,
      tipoDoacao: tipoDoacao ?? this.tipoDoacao,
      frequencia: frequencia ?? this.frequencia,
      valorEstimado: valorEstimado ?? this.valorEstimado,
      ativo: ativo ?? this.ativo,
      observacoes: observacoes ?? this.observacoes,
      consentimentoWhatsapp:
          consentimentoWhatsapp ?? this.consentimentoWhatsapp,
      lembreteAutomatico: lembreteAutomatico,
      proximoLembrete: proximoLembrete,
      origem: origem,
      dataCadastro: dataCadastro,
    );
  }
}

/// Resumo calculado pela API a partir das doações confirmadas.
class ResumoDoador {
  ResumoDoador({
    required this.primeiraDoacao,
    required this.ultimaDoacao,
    required this.quantidade,
    required this.totalDoado,
    required this.periodicidade,
    required this.pendentes,
  });

  final DateTime? primeiraDoacao;
  final DateTime? ultimaDoacao;
  final int quantidade;
  final double totalDoado;
  final String periodicidade;
  final int pendentes;

  static const _rotulos = {
    'SEM_DOACOES': 'Sem doações',
    'UNICA': 'Doação única',
    'SEMANAL': 'Semanal',
    'QUINZENAL': 'Quinzenal',
    'MENSAL': 'Mensal',
    'TRIMESTRAL': 'Trimestral',
    'SEMESTRAL': 'Semestral',
    'ANUAL': 'Anual',
    'ESPORADICA': 'Esporádica',
  };

  String get periodicidadeLabel => _rotulos[periodicidade] ?? periodicidade;

  factory ResumoDoador.fromJson(Map<String, dynamic> json) => ResumoDoador(
        primeiraDoacao: lerData(json['primeiraDoacao']),
        ultimaDoacao: lerData(json['ultimaDoacao']),
        quantidade: (json['quantidade'] as num?)?.toInt() ?? 0,
        totalDoado: lerDecimal(json['totalDoado']) ?? 0,
        periodicidade: json['periodicidade'] as String? ?? 'SEM_DOACOES',
        pendentes: (json['pendentes'] as num?)?.toInt() ?? 0,
      );
}

/// Prévia da agenda de lembretes ao trocar a frequência (GET /doadores/:id/agenda).
class AgendaDoador {
  AgendaDoador({
    required this.frequenciaAtual,
    required this.frequenciaNova,
    required this.ultimaDoacao,
    required this.proximoLembreteAtual,
    required this.proximoLembreteNovo,
    required this.atrasado,
    required this.proximasDatas,
    required this.lembreteAutomatico,
    required this.podeReceber,
  });

  final FrequenciaDoacao frequenciaAtual;
  final FrequenciaDoacao frequenciaNova;
  final DateTime? ultimaDoacao;
  final DateTime? proximoLembreteAtual;
  final DateTime? proximoLembreteNovo;
  final bool atrasado;
  final List<DateTime> proximasDatas;
  final bool lembreteAutomatico;

  /// Ativo e com autorização de WhatsApp.
  final bool podeReceber;

  factory AgendaDoador.fromJson(Map<String, dynamic> json) => AgendaDoador(
        frequenciaAtual: FrequenciaDoacao.fromApi(json['frequenciaAtual'] as String?),
        frequenciaNova: FrequenciaDoacao.fromApi(json['frequenciaNova'] as String?),
        ultimaDoacao: lerData(json['ultimaDoacao']),
        proximoLembreteAtual: lerData(json['proximoLembreteAtual']),
        proximoLembreteNovo: lerData(json['proximoLembreteNovo']),
        atrasado: json['atrasado'] as bool? ?? false,
        proximasDatas: (json['proximasDatas'] as List? ?? [])
            .map((d) => lerData(d)!)
            .toList(),
        lembreteAutomatico: json['lembreteAutomatico'] as bool? ?? false,
        podeReceber: json['podeReceber'] as bool? ?? false,
      );
}

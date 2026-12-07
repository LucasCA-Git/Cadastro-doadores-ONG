/// Tipo de contribuição que o doador oferece.
enum TipoDoacao {
  financeira,
  itensBens,
  servicosVoluntariado;

  String get label {
    switch (this) {
      case TipoDoacao.financeira:
        return 'Financeira';
      case TipoDoacao.itensBens:
        return 'Itens / Bens';
      case TipoDoacao.servicosVoluntariado:
        return 'Serviços / Voluntariado';
    }
  }
}

/// Frequência com que a doação costuma acontecer.
enum FrequenciaDoacao {
  unica,
  mensal,
  trimestral,
  anual;

  String get label {
    switch (this) {
      case FrequenciaDoacao.unica:
        return 'Única';
      case FrequenciaDoacao.mensal:
        return 'Mensal';
      case FrequenciaDoacao.trimestral:
        return 'Trimestral';
      case FrequenciaDoacao.anual:
        return 'Anual';
    }
  }
}

/// Representa um doador cadastrado na ONG Santo Angelus.
///
/// Este é o modelo mínimo para o MVP (cadastro + consulta). Campos como
/// histórico de doações efetivas, recibos e vínculo com projetos
/// específicos (Colo de Mãe, Missão de Rua, etc.) ficam para uma
/// próxima fase, descrita na documentação do projeto.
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
    DateTime? dataCadastro,
  }) : dataCadastro = dataCadastro ?? DateTime.now();

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome,
      'telefone': telefone,
      'email': email,
      'endereco': endereco,
      'tipo_doacao': tipoDoacao.name,
      'frequencia': frequencia.name,
      'valor_estimado': valorEstimado,
      'ativo': ativo ? 1 : 0,
      'observacoes': observacoes,
      'data_cadastro': dataCadastro.toIso8601String(),
    };
  }

  factory Doador.fromMap(Map<String, dynamic> map) {
    return Doador(
      id: map['id'] as String,
      nome: map['nome'] as String,
      telefone: map['telefone'] as String,
      email: map['email'] as String?,
      endereco: map['endereco'] as String?,
      tipoDoacao: TipoDoacao.values.byName(map['tipo_doacao'] as String),
      frequencia: FrequenciaDoacao.values.byName(map['frequencia'] as String),
      valorEstimado: (map['valor_estimado'] as num?)?.toDouble(),
      ativo: (map['ativo'] as int? ?? 1) == 1,
      observacoes: map['observacoes'] as String?,
      dataCadastro: DateTime.parse(map['data_cadastro'] as String),
    );
  }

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
      dataCadastro: dataCadastro,
    );
  }
}

import '../core/formatters.dart';
import 'doacao.dart';
import 'doador.dart';

enum Agrupamento {
  semana('semana', 'Semana'),
  mes('mes', 'Mês'),
  ano('ano', 'Ano');

  const Agrupamento(this.api, this.label);

  final String api;
  final String label;
}

class PontoSerie {
  PontoSerie(this.periodo, this.valor, this.quantidade);

  final DateTime periodo;
  final double valor;
  final int quantidade;
}

class TopDoador {
  TopDoador(this.doadorId, this.nome, this.quantidade, this.valor);

  final String doadorId;
  final String nome;
  final int quantidade;
  final double valor;
}

class DoadorSemDoar {
  DoadorSemDoar(this.id, this.nome, this.telefone, this.frequencia, this.ultima);

  final String id;
  final String nome;
  final String telefone;
  final FrequenciaDoacao frequencia;
  final DateTime? ultima;
}

class Dashboard {
  Dashboard({
    required this.de,
    required this.ate,
    required this.arrecadado,
    required this.quantidade,
    required this.doadoresUnicos,
    required this.ticketMedio,
    required this.novosCadastros,
    required this.primeirasDoacoes,
    required this.serie,
    required this.porTipo,
    required this.porStatus,
    required this.topDoadores,
    required this.doadoresSemDoar,
    required this.diasAlerta,
  });

  final DateTime de;
  final DateTime ate;
  final double arrecadado;
  final int quantidade;
  final int doadoresUnicos;
  final double ticketMedio;
  final int novosCadastros;
  final int primeirasDoacoes;
  final List<PontoSerie> serie;

  /// Tipo → (quantidade, valor)
  final Map<TipoDoacao, (int, double)> porTipo;

  /// Status → (quantidade, valor)
  final Map<StatusDoacao, (int, double)> porStatus;
  final List<TopDoador> topDoadores;
  final List<DoadorSemDoar> doadoresSemDoar;
  final int diasAlerta;

  static int _int(dynamic v) => (v as num?)?.toInt() ?? 0;

  factory Dashboard.fromJson(Map<String, dynamic> json) {
    final totais = json['totais'] as Map<String, dynamic>;
    final periodo = json['periodo'] as Map<String, dynamic>;
    return Dashboard(
      de: lerData(periodo['de'])!,
      ate: lerData(periodo['ate'])!,
      arrecadado: lerDecimal(totais['arrecadado']) ?? 0,
      quantidade: _int(totais['quantidade']),
      doadoresUnicos: _int(totais['doadoresUnicos']),
      ticketMedio: lerDecimal(totais['ticketMedio']) ?? 0,
      novosCadastros: _int(totais['novosCadastros']),
      primeirasDoacoes: _int(totais['primeirasDoacoes']),
      serie: (json['serie'] as List)
          .cast<Map<String, dynamic>>()
          .map((p) => PontoSerie(
                lerData(p['periodo'])!,
                lerDecimal(p['valor']) ?? 0,
                _int(p['quantidade']),
              ))
          .toList(),
      porTipo: {
        for (final t in (json['porTipo'] as List).cast<Map<String, dynamic>>())
          TipoDoacao.fromApi(t['tipo'] as String):
              (_int(t['quantidade']), lerDecimal(t['valor']) ?? 0),
      },
      porStatus: {
        for (final s in (json['porStatus'] as List).cast<Map<String, dynamic>>())
          StatusDoacao.fromApi(s['status'] as String):
              (_int(s['quantidade']), lerDecimal(s['valor']) ?? 0),
      },
      topDoadores: (json['topDoadores'] as List)
          .cast<Map<String, dynamic>>()
          .map((t) => TopDoador(
                t['doadorId'] as String,
                t['nome'] as String,
                _int(t['quantidade']),
                lerDecimal(t['valor']) ?? 0,
              ))
          .toList(),
      doadoresSemDoar: (json['doadoresSemDoar'] as List)
          .cast<Map<String, dynamic>>()
          .map((d) => DoadorSemDoar(
                d['id'] as String,
                d['nome'] as String,
                d['telefone'] as String,
                FrequenciaDoacao.fromApi(d['frequencia'] as String?),
                lerData(d['ultima']),
              ))
          .toList(),
      diasAlerta: _int(json['diasAlertaInatividade']),
    );
  }
}

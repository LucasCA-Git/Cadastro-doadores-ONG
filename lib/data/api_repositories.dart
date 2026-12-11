import '../core/api/api_client.dart';
import '../models/dashboard.dart';
import '../models/doacao.dart';
import '../models/doador.dart';
import '../models/evento.dart';
import '../models/lembrete.dart';

String _iso(DateTime d) => d.toUtc().toIso8601String();

/// Acesso a `/api/doacoes`.
class DoacaoRepository {
  DoacaoRepository(this._api);

  final ApiClient _api;

  Future<(List<Doacao>, int)> listar({
    StatusDoacao? status,
    String? doadorId,
    String? eventoId,
    DateTime? de,
    DateTime? ate,
    int pagina = 1,
  }) async {
    final r = await _api.get('/doacoes', query: {
      'status': status?.api,
      'doadorId': doadorId,
      'eventoId': eventoId,
      'de': de == null ? null : _iso(de),
      'ate': ate == null ? null : _iso(ate),
      'pagina': '$pagina',
      'porPagina': '50',
    }) as Map<String, dynamic>;
    final itens = (r['itens'] as List)
        .cast<Map<String, dynamic>>()
        .map(Doacao.fromJson)
        .toList();
    return (itens, (r['total'] as num).toInt());
  }

  Future<Doacao> obter(String id) async =>
      Doacao.fromJson(await _api.get('/doacoes/$id') as Map<String, dynamic>);

  Future<Doacao> criar({
    required String doadorId,
    String? eventoId,
    required TipoDoacao tipo,
    double? valor,
    String? descricaoItens,
    FormaPagamento? formaPagamento,
    required DateTime dataDoacao,
    String? observacoes,
    bool confirmar = false,
  }) async {
    final r = await _api.post('/doacoes', {
      'doadorId': doadorId,
      if (eventoId != null) 'eventoId': eventoId,
      'tipo': tipo.api,
      if (valor != null) 'valor': valor,
      if (descricaoItens != null && descricaoItens.isNotEmpty)
        'descricaoItens': descricaoItens,
      if (formaPagamento != null) 'formaPagamento': formaPagamento.api,
      'dataDoacao': _iso(dataDoacao),
      if (observacoes != null && observacoes.isNotEmpty) 'observacoes': observacoes,
      'confirmar': confirmar,
    });
    return Doacao.fromJson(r as Map<String, dynamic>);
  }

  Future<Doacao> confirmar(String id) async => Doacao.fromJson(
      await _api.post('/doacoes/$id/confirmar') as Map<String, dynamic>);

  Future<Doacao> cancelar(String id, String motivo) async => Doacao.fromJson(
      await _api.post('/doacoes/$id/cancelar', {'motivo': motivo})
          as Map<String, dynamic>);

  Future<List<RegistroAuditoria>> historico(String id) async =>
      ((await _api.get('/doacoes/$id/historico')) as List)
          .cast<Map<String, dynamic>>()
          .map(RegistroAuditoria.fromJson)
          .toList();
}

/// Acesso a `/api/dashboard`.
class DashboardRepository {
  DashboardRepository(this._api);

  final ApiClient _api;

  Future<Dashboard> carregar({
    required DateTime de,
    required DateTime ate,
    required Agrupamento agrupamento,
  }) async =>
      Dashboard.fromJson(await _api.get('/dashboard', query: {
        'de': _iso(de),
        'ate': _iso(ate),
        'agrupamento': agrupamento.api,
      }) as Map<String, dynamic>);
}

/// Acesso a `/api/eventos`.
class EventoRepository {
  EventoRepository(this._api);

  final ApiClient _api;

  Future<List<Evento>> listar() async => ((await _api.get('/eventos')) as List)
      .cast<Map<String, dynamic>>()
      .map(Evento.fromJson)
      .toList();

  Future<Evento> salvar({
    String? id,
    required String nome,
    String? descricao,
    required DateTime dataEvento,
    required String mensagem,
    String? oracao,
    String? imagemUrl,
    String? whatsappTemplate,
    double? metaValor,
    bool filtroApenasAtivos = true,
    TipoDoacao? filtroTipoDoacao,
    FrequenciaDoacao? filtroFrequencia,
    RecorrenciaEvento recorrencia = RecorrenciaEvento.nenhuma,
    int? diaSemana,
    String horaEnvio = '09:00',
    List<DateTime> datasEnvio = const [],
    bool automacaoAtiva = false,
  }) async {
    final corpo = <String, dynamic>{
      'nome': nome,
      'descricao': descricao,
      'dataEvento': _iso(dataEvento),
      'mensagem': mensagem,
      'oracao': (oracao?.isEmpty ?? true) ? null : oracao,
      'imagemUrl': imagemUrl,
      if (whatsappTemplate != null && whatsappTemplate.isNotEmpty)
        'whatsappTemplate': whatsappTemplate,
      if (metaValor != null) 'metaValor': metaValor,
      'filtroApenasAtivos': filtroApenasAtivos,
      'filtroTipoDoacao': filtroTipoDoacao?.api,
      'filtroFrequencia': filtroFrequencia?.api,
      'recorrencia': recorrencia.api,
      'diaSemana': diaSemana,
      'horaEnvio': horaEnvio,
      // Meio-dia evita que o fuso troque o dia escolhido.
      'datasEnvio': datasEnvio
          .map((d) => _iso(DateTime(d.year, d.month, d.day, 12)))
          .toList(),
      'automacaoAtiva': automacaoAtiva,
    };
    final r = id == null
        ? await _api.post('/eventos', corpo)
        : await _api.patch('/eventos/$id', corpo);
    return Evento.fromJson(r as Map<String, dynamic>);
  }

  Future<void> cancelar(String id) =>
      _api.patch('/eventos/$id', {'status': 'CANCELADO'});

  Future<ResumoEvento> resumo(String id) async => ResumoEvento.fromJson(
      await _api.get('/eventos/$id/resumo') as Map<String, dynamic>);

  Future<PublicoEvento> publico(String id) async => PublicoEvento.fromJson(
      await _api.get('/eventos/$id/publico') as Map<String, dynamic>);

  Future<List<EnvioMensagem>> envios(String id, {String? status}) async =>
      ((await _api.get('/eventos/$id/envios', query: {'status': status}))
              as List)
          .cast<Map<String, dynamic>>()
          .map(EnvioMensagem.fromJson)
          .toList();

  /// Envia a imagem do evento e devolve o caminho salvo na API.
  Future<String> enviarImagem(List<int> bytes, String nomeArquivo) =>
      _api.enviarImagem(bytes, nomeArquivo);

  String urlImagem(String caminho) => _api.urlArquivo(caminho);

  /// Retorna (enfileirados, público, modo simulação).
  Future<(int, int, bool)> disparar(String id) async {
    final r = await _api.post('/eventos/$id/disparar') as Map<String, dynamic>;
    return (
      (r['enfileirados'] as num).toInt(),
      (r['publico'] as num).toInt(),
      r['modoSimulacao'] as bool? ?? false,
    );
  }
}

/// Acesso a `/api/lembretes` e à automação.
class LembreteRepository {
  LembreteRepository(this._api);

  final ApiClient _api;

  Future<List<Lembrete>> listar({StatusLembrete? status}) async =>
      ((await _api.get('/lembretes', query: {'status': status?.api})) as List)
          .cast<Map<String, dynamic>>()
          .map(Lembrete.fromJson)
          .toList();

  Future<int> pendentes() async =>
      ((await _api.get('/lembretes/pendentes/total')) as Map<String, dynamic>)['total']
          as int;

  Future<void> aprovar(String id) => _api.post('/lembretes/$id/aprovar');

  Future<void> ignorar(String id) => _api.post('/lembretes/$id/ignorar');

  Future<int> aprovarTodos() async =>
      ((await _api.post('/lembretes/aprovar-todos')) as Map<String, dynamic>)['aprovados']
          as int;

  /// Roda a automação agora (eventos agendados + lembretes), sem esperar 10 min.
  Future<Map<String, dynamic>> executarAutomacao() async =>
      await _api.post('/automacao/executar') as Map<String, dynamic>;
}

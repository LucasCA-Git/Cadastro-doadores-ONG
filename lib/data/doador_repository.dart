import '../core/api/api_client.dart';
import '../models/doador.dart';

/// Contrato de acesso a dados dos doadores.
///
/// [ApiDoadorRepository] é a implementação usada pelo app (API NestJS).
/// [InMemoryDoadorRepository] continua disponível para testes e demonstrações
/// sem backend.
abstract class DoadorRepository {
  Future<List<Doador>> listar();
  Future<void> adicionar(Doador doador);
  Future<void> atualizar(Doador doador);
  Future<void> remover(String id);
}

/// Implementação real: fala com a API (`/api/doadores`).
class ApiDoadorRepository implements DoadorRepository {
  ApiDoadorRepository(this._api);

  final ApiClient _api;

  @override
  Future<List<Doador>> listar() async {
    final lista = await _api.get('/doadores') as List;
    return lista.cast<Map<String, dynamic>>().map(Doador.fromJson).toList();
  }

  @override
  Future<void> adicionar(Doador doador) => _api.post('/doadores', doador.toJson());

  @override
  Future<void> atualizar(Doador doador) =>
      _api.patch('/doadores/${doador.id}', doador.toJson());

  /// Na API o doador é inativado (o histórico de doações é preservado).
  @override
  Future<void> remover(String id) => _api.delete('/doadores/$id');

  Future<ResumoDoador> resumo(String id) async => ResumoDoador.fromJson(
        await _api.get('/doadores/$id/resumo') as Map<String, dynamic>,
      );

  /// Prévia da agenda de lembretes com outra frequência.
  Future<AgendaDoador> agenda(String id, FrequenciaDoacao frequencia) async =>
      AgendaDoador.fromJson(await _api.get('/doadores/$id/agenda',
          query: {'frequencia': frequencia.api}) as Map<String, dynamic>);

  /// Admin aprova a troca de frequência (e, se quiser, o envio automático).
  Future<Doador> alterarFrequencia(
    String id,
    FrequenciaDoacao frequencia, {
    bool? lembreteAutomatico,
  }) async =>
      Doador.fromJson(await _api.post('/doadores/$id/frequencia', {
        'frequencia': frequencia.api,
        if (lembreteAutomatico != null) 'lembreteAutomatico': lembreteAutomatico,
      }) as Map<String, dynamic>);
}

/// Implementação simples em memória, com alguns registros de exemplo
/// para já demonstrar a listagem, busca e o cadastro funcionando.
class InMemoryDoadorRepository implements DoadorRepository {
  final List<Doador> _doadores = [
    Doador(
      id: '1',
      nome: 'Maria de Fátima Souza',
      telefone: '(81) 99999-1111',
      email: 'maria.fatima@example.com',
      tipoDoacao: TipoDoacao.financeira,
      frequencia: FrequenciaDoacao.mensal,
      valorEstimado: 50,
      observacoes: 'Apoia o Colo de Mãe.',
    ),
    Doador(
      id: '2',
      nome: 'Supermercado Bom Preço',
      telefone: '(81) 98888-2222',
      tipoDoacao: TipoDoacao.itensBens,
      frequencia: FrequenciaDoacao.mensal,
      observacoes: 'Doa alimentos para a Sopa Santa Dulce e São Francisco.',
    ),
    Doador(
      id: '3',
      nome: 'João Pedro Alves',
      telefone: '(81) 97777-3333',
      tipoDoacao: TipoDoacao.servicosVoluntariado,
      frequencia: FrequenciaDoacao.unica,
      ativo: false,
      observacoes: 'Ajudou na reforma do espaço do Caminhando na Fé.',
    ),
  ];

  @override
  Future<List<Doador>> listar() async {
    // Pequeno delay simulando uma chamada assíncrona real (rede/banco).
    await Future.delayed(const Duration(milliseconds: 150));
    return List.unmodifiable(_doadores);
  }

  @override
  Future<void> adicionar(Doador doador) async {
    _doadores.add(doador);
  }

  @override
  Future<void> atualizar(Doador doador) async {
    final index = _doadores.indexWhere((d) => d.id == doador.id);
    if (index != -1) {
      _doadores[index] = doador;
    }
  }

  @override
  Future<void> remover(String id) async {
    _doadores.removeWhere((d) => d.id == id);
  }
}

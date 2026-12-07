import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/doador.dart';
import 'doador_repository.dart';

/// Implementação real do [DoadorRepository] usando o Cloud Firestore.
///
/// Cada doador vira um documento na coleção `doadores`, usando o próprio
/// `id` do doador como ID do documento. Como implementa a mesma interface
/// do repositório em memória, nenhuma tela precisou ser alterada.
///
/// O acesso é protegido pelas regras em `firestore.rules`: só usuários
/// autenticados (voluntários logados no app) conseguem ler ou gravar.
class FirebaseDoadorRepository implements DoadorRepository {
  FirebaseDoadorRepository({FirebaseFirestore? firestore})
      : _colecao =
            (firestore ?? FirebaseFirestore.instance).collection('doadores');

  final CollectionReference<Map<String, dynamic>> _colecao;

  @override
  Future<List<Doador>> listar() async {
    final snapshot = await _colecao.orderBy('nome').get();
    return snapshot.docs
        .map((doc) => _deMapa(doc.id, doc.data()))
        .toList(growable: false);
  }

  @override
  Future<void> adicionar(Doador doador) {
    return _colecao.doc(doador.id).set(_paraMapa(doador));
  }

  @override
  Future<void> atualizar(Doador doador) {
    return _colecao.doc(doador.id).update(_paraMapa(doador));
  }

  @override
  Future<void> remover(String id) {
    return _colecao.doc(id).delete();
  }

  // ---------------------------------------------------------------------
  // Conversão Doador <-> documento do Firestore
  // ---------------------------------------------------------------------

  Map<String, dynamic> _paraMapa(Doador d) {
    return {
      'nome': d.nome,
      'telefone': d.telefone,
      'email': d.email,
      'endereco': d.endereco,
      'tipoDoacao': d.tipoDoacao.name,
      'frequencia': d.frequencia.name,
      'valorEstimado': d.valorEstimado,
      'ativo': d.ativo,
      'observacoes': d.observacoes,
      'dataCadastro': Timestamp.fromDate(d.dataCadastro),
    };
  }

  Doador _deMapa(String id, Map<String, dynamic> m) {
    return Doador(
      id: id,
      nome: m['nome'] as String? ?? '',
      telefone: m['telefone'] as String? ?? '',
      email: m['email'] as String?,
      endereco: m['endereco'] as String?,
      tipoDoacao: TipoDoacao.values.firstWhere(
        (t) => t.name == m['tipoDoacao'],
        orElse: () => TipoDoacao.financeira,
      ),
      frequencia: FrequenciaDoacao.values.firstWhere(
        (f) => f.name == m['frequencia'],
        orElse: () => FrequenciaDoacao.unica,
      ),
      valorEstimado: (m['valorEstimado'] as num?)?.toDouble(),
      ativo: m['ativo'] as bool? ?? true,
      observacoes: m['observacoes'] as String?,
      dataCadastro: (m['dataCadastro'] as Timestamp?)?.toDate(),
    );
  }
}

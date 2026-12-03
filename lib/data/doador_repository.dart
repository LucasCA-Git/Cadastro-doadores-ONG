import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/doador.dart';

abstract class DoadorRepository {
  Future<List<Doador>> listar();
  Future<void> adicionar(Doador doador);
  Future<void> atualizar(Doador doador);
  Future<void> remover(String id);
}

class LocalDoadorRepository implements DoadorRepository {
  static const _chave = 'santo_angelus.doadores.v1';

  final _preferencias = SharedPreferencesAsync();
  Future<void> _ultimaEscrita = Future.value();

  List<Doador> _exemplos() => [
        Doador(
          id: '1',
          nome: 'Maria de Fátima Souza',
          telefone: '(00) 90000-0001',
          email: 'maria.fatima@example.com',
          tipoDoacao: TipoDoacao.financeira,
          frequencia: FrequenciaDoacao.mensal,
          valorEstimado: 50,
          observacoes: 'Apoia o Colo de Mãe.',
        ),
        Doador(
          id: '2',
          nome: 'Supermercado Bom Preço',
          telefone: '(00) 90000-0002',
          tipoDoacao: TipoDoacao.itensBens,
          frequencia: FrequenciaDoacao.mensal,
          observacoes: 'Doa alimentos para a Sopa Santa Dulce e São Francisco.',
        ),
        Doador(
          id: '3',
          nome: 'João Pedro Alves',
          telefone: '(00) 90000-0003',
          tipoDoacao: TipoDoacao.servicosVoluntariado,
          frequencia: FrequenciaDoacao.unica,
          ativo: false,
          observacoes: 'Ajudou na reforma do espaço do Caminhando na Fé.',
        ),
      ];

  Future<List<Doador>> _ler() async {
    final dados = await _preferencias.getString(_chave);
    if (dados == null) return _exemplos();
    final registros = jsonDecode(dados) as List<dynamic>;
    return registros
        .map((registro) => Doador.fromJson(registro as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Doador>> listar() async {
    await _ultimaEscrita;
    return List.unmodifiable(await _ler());
  }

  Future<void> _alterar(void Function(List<Doador>) editar) {
    final escrita = _ultimaEscrita.then((_) async {
      final doadores = await _ler();
      editar(doadores);
      await _preferencias.setString(_chave, jsonEncode(doadores));
    });
    _ultimaEscrita = escrita.then<void>((_) {}, onError: (Object _) {});
    return escrita;
  }

  @override
  Future<void> adicionar(Doador doador) =>
      _alterar((doadores) => doadores.add(doador));

  @override
  Future<void> atualizar(Doador doador) => _alterar((doadores) {
        final index = doadores.indexWhere((d) => d.id == doador.id);
        if (index == -1) throw StateError('Cadastro removido.');
        doadores[index] = doador;
      });

  @override
  Future<void> remover(String id) =>
      _alterar((doadores) => doadores.removeWhere((d) => d.id == id));
}

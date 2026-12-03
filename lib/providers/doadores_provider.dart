import 'package:flutter/foundation.dart';

import '../data/doador_repository.dart';
import '../models/doador.dart';

/// Mantém a lista de doadores e os indicadores do painel.
class DoadoresProvider extends ChangeNotifier {
  DoadoresProvider(this._repository) {
    carregar();
  }

  final DoadorRepository _repository;

  List<Doador> _doadores = [];
  bool _carregando = false;
  bool _erroAoCarregar = false;
  int _carregamento = 0;

  bool get carregando => _carregando;
  bool get erroAoCarregar => _erroAoCarregar;

  List<Doador> filtrar(String busca, {bool? ativo, TipoDoacao? tipo}) {
    final termo = _normalizar(busca.trim());
    final digitos = termo.replaceAll(RegExp(r'\D'), '');
    final buscaNumero =
        digitos.isNotEmpty && !RegExp(r'[^0-9\s()+-]').hasMatch(termo);
    return _doadores.where((doador) {
      if (ativo != null && doador.ativo != ativo) return false;
      if (tipo != null && doador.tipoDoacao != tipo) return false;
      return termo.isEmpty ||
          _normalizar(doador.nome).contains(termo) ||
          _normalizar(doador.email ?? '').contains(termo) ||
          (buscaNumero &&
              doador.telefone.replaceAll(RegExp(r'\D'), '').contains(digitos));
    }).toList()
      ..sort((a, b) => _normalizar(a.nome).compareTo(_normalizar(b.nome)));
  }

  String _normalizar(String texto) {
    return texto
        .toLowerCase()
        .replaceAll(RegExp('[àáâãä]'), 'a')
        .replaceAll(RegExp('[èéêë]'), 'e')
        .replaceAll(RegExp('[ìíîï]'), 'i')
        .replaceAll(RegExp('[òóôõö]'), 'o')
        .replaceAll(RegExp('[ùúûü]'), 'u')
        .replaceAll('ç', 'c');
  }

  int get totalDoadores => _doadores.length;
  int get totalAtivos => _doadores.where((d) => d.ativo).length;
  int get totalDoacoesMensais => _doadores
      .where((d) => d.ativo && d.frequencia == FrequenciaDoacao.mensal)
      .length;

  Future<void> carregar() async {
    final carregamento = ++_carregamento;
    _carregando = true;
    notifyListeners();
    try {
      final doadores = await _repository.listar();
      if (carregamento == _carregamento) {
        _doadores = doadores;
        _erroAoCarregar = false;
      }
    } catch (_) {
      if (carregamento == _carregamento) _erroAoCarregar = true;
    } finally {
      if (carregamento == _carregamento) {
        _carregando = false;
        notifyListeners();
      }
    }
  }

  Future<void> adicionar(Doador doador) async {
    await _repository.adicionar(doador);
    await carregar();
  }

  Future<void> atualizar(Doador doador) async {
    await _repository.atualizar(doador);
    await carregar();
  }

  Future<void> remover(String id) async {
    await _repository.remover(id);
    await carregar();
  }

  Doador? buscarPorId(String id) {
    try {
      return _doadores.firstWhere((d) => d.id == id);
    } catch (_) {
      return null;
    }
  }
}

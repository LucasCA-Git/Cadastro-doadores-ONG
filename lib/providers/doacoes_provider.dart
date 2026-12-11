import 'package:flutter/foundation.dart';

import '../data/api_repositories.dart';
import '../models/doacao.dart';

/// Lista de doações com filtro por status.
class DoacoesProvider extends ChangeNotifier {
  DoacoesProvider(this.repo);

  final DoacaoRepository repo;

  List<Doacao> _doacoes = [];
  int _total = 0;
  bool _carregando = false;
  String? _erro;
  StatusDoacao? _filtroStatus;

  List<Doacao> get doacoes => List.unmodifiable(_doacoes);
  int get total => _total;
  bool get carregando => _carregando;
  String? get erro => _erro;
  StatusDoacao? get filtroStatus => _filtroStatus;

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      final (itens, total) = await repo.listar(status: _filtroStatus);
      _doacoes = itens;
      _total = total;
    } catch (e) {
      _erro = e.toString();
    }
    _carregando = false;
    notifyListeners();
  }

  void filtrar(StatusDoacao? status) {
    _filtroStatus = status;
    carregar();
  }
}

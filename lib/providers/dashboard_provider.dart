import 'package:flutter/foundation.dart';

import '../data/api_repositories.dart';
import '../models/dashboard.dart';

/// Período pré-definido do dashboard.
enum PeriodoRapido {
  ultimos30('Últimos 30 dias'),
  ultimos90('Últimos 3 meses'),
  anoAtual('Este ano'),
  ultimos12('Últimos 12 meses');

  const PeriodoRapido(this.label);

  final String label;
}

class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._repo);

  final DashboardRepository _repo;

  Dashboard? _dados;
  String? _erro;
  bool _carregando = false;
  PeriodoRapido _periodo = PeriodoRapido.ultimos12;
  Agrupamento _agrupamento = Agrupamento.mes;

  Dashboard? get dados => _dados;
  String? get erro => _erro;
  bool get carregando => _carregando;
  PeriodoRapido get periodo => _periodo;
  Agrupamento get agrupamento => _agrupamento;

  (DateTime, DateTime) _intervalo() {
    final agora = DateTime.now();
    final fim = DateTime(agora.year, agora.month, agora.day, 23, 59, 59);
    final hoje = DateTime(agora.year, agora.month, agora.day);
    switch (_periodo) {
      case PeriodoRapido.ultimos30:
        return (hoje.subtract(const Duration(days: 30)), fim);
      case PeriodoRapido.ultimos90:
        return (hoje.subtract(const Duration(days: 90)), fim);
      case PeriodoRapido.anoAtual:
        return (DateTime(agora.year), fim);
      case PeriodoRapido.ultimos12:
        return (DateTime(agora.year - 1, agora.month, agora.day), fim);
    }
  }

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      final (de, ate) = _intervalo();
      _dados = await _repo.carregar(de: de, ate: ate, agrupamento: _agrupamento);
    } catch (e) {
      _erro = e.toString();
    }
    _carregando = false;
    notifyListeners();
  }

  void mudarPeriodo(PeriodoRapido p) {
    _periodo = p;
    // Agrupamento coerente com o tamanho do período.
    if (p == PeriodoRapido.ultimos30 && _agrupamento == Agrupamento.ano) {
      _agrupamento = Agrupamento.semana;
    }
    carregar();
  }

  void mudarAgrupamento(Agrupamento a) {
    _agrupamento = a;
    carregar();
  }
}

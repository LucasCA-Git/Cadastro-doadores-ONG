import 'package:flutter/foundation.dart';

import '../data/api_repositories.dart';
import '../models/evento.dart';

class EventosProvider extends ChangeNotifier {
  EventosProvider(this.repo);

  final EventoRepository repo;

  List<Evento> _eventos = [];
  bool _carregando = false;
  String? _erro;

  List<Evento> get eventos => List.unmodifiable(_eventos);
  bool get carregando => _carregando;
  String? get erro => _erro;

  Future<void> carregar() async {
    _carregando = true;
    _erro = null;
    notifyListeners();
    try {
      _eventos = await repo.listar();
    } catch (e) {
      _erro = e.toString();
    }
    _carregando = false;
    notifyListeners();
  }
}

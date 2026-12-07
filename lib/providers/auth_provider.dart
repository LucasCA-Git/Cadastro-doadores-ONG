import 'package:flutter/foundation.dart';

import '../data/auth_repository.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this._repository) {
    restaurarSessao();
  }

  final AuthRepository _repository;

  UsuarioLogado? _usuario;
  bool _inicializando = true;
  bool _carregando = false;
  String? _erro;

  UsuarioLogado? get usuario => _usuario;
  bool get autenticado => _usuario != null;
  bool get inicializando => _inicializando;
  bool get carregando => _carregando;
  String? get erro => _erro;

  Future<void> restaurarSessao() async {
    _inicializando = true;
    notifyListeners();
    _usuario = await _repository.sessaoAtual();
    _inicializando = false;
    notifyListeners();
  }

  Future<bool> login(String usuario, String senha) async {
    _erro = null;
    _carregando = true;
    notifyListeners();
    try {
      _usuario = await _repository.login(usuario: usuario, senha: senha);
      if (_usuario == null) {
        _erro = 'Usuário ou senha inválidos.';
      }
    } catch (e) {
      _erro = 'Não foi possível entrar. Tente novamente.';
    }
    _carregando = false;
    notifyListeners();
    return _usuario != null;
  }

  Future<void> logout() async {
    await _repository.logout();
    _usuario = null;
    notifyListeners();
  }
}

import 'package:flutter/foundation.dart';

import '../core/api/api_client.dart';

/// Sessão do usuário (admin/operador). O token fica salvo no aparelho.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._api) {
    _api.onNaoAutorizado = () {
      _nome = null;
      _papel = null;
      notifyListeners();
    };
  }

  final ApiClient _api;

  bool _iniciando = true;
  String? _nome;
  String? _papel;

  bool get iniciando => _iniciando;
  bool get logado => _api.autenticado;
  String? get nome => _nome;
  bool get isAdmin => _papel == 'ADMIN';

  /// Restaura a sessão salva (se o token ainda for válido).
  Future<void> iniciar() async {
    await _api.carregarToken();
    if (_api.autenticado) {
      try {
        final me = await _api.get('/auth/me') as Map<String, dynamic>;
        _nome = me['nome'] as String?;
        _papel = me['papel'] as String?;
      } on ApiException catch (e) {
        // Sem conexão: mantém o token e tenta de novo nas próximas chamadas.
        if (e.naoAutorizado) await _api.salvarToken(null);
      }
    }
    _iniciando = false;
    notifyListeners();
  }

  Future<void> entrar(String email, String senha) async {
    final r = await _api.post('/auth/login', {'email': email, 'senha': senha})
        as Map<String, dynamic>;
    await _api.salvarToken(r['token'] as String);
    final usuario = r['usuario'] as Map<String, dynamic>;
    _nome = usuario['nome'] as String?;
    _papel = usuario['papel'] as String?;
    notifyListeners();
  }

  /// Pede um código de recuperação para o e-mail. Devolve a mensagem da API.
  Future<String> esqueciSenha(String email) async {
    final r = await _api.post('/auth/esqueci-senha', {'email': email})
        as Map<String, dynamic>;
    return r['mensagem'] as String;
  }

  /// Troca a senha usando o código recebido por e-mail.
  Future<String> redefinirSenha(
    String email,
    String codigo,
    String novaSenha,
  ) async {
    final r = await _api.post('/auth/redefinir-senha', {
      'email': email,
      'codigo': codigo,
      'novaSenha': novaSenha,
    }) as Map<String, dynamic>;
    return r['mensagem'] as String;
  }

  Future<void> sair() async {
    await _api.salvarToken(null);
    _nome = null;
    _papel = null;
    notifyListeners();
  }
}

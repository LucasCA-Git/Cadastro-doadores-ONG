import 'package:shared_preferences/shared_preferences.dart';

import 'app_database.dart';

class UsuarioLogado {
  const UsuarioLogado({required this.usuario, required this.nome});

  final String usuario;
  final String nome;
}

class AuthRepository {
  AuthRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  static const _chaveUsuario = 'usuario_logado';
  static const _chaveNome = 'nome_logado';

  final AppDatabase _database;

  Future<UsuarioLogado?> sessaoAtual() async {
    final prefs = await SharedPreferences.getInstance();
    final usuario = prefs.getString(_chaveUsuario);
    final nome = prefs.getString(_chaveNome);
    if (usuario == null || nome == null) return null;
    return UsuarioLogado(usuario: usuario, nome: nome);
  }

  Future<UsuarioLogado?> login({
    required String usuario,
    required String senha,
  }) async {
    final db = await _database.database;
    final rows = await db.query(
      'usuarios',
      where: 'usuario = ? AND senha_hash = ?',
      whereArgs: [usuario.trim().toLowerCase(), AppDatabase.hashSenha(senha)],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final logado = UsuarioLogado(
      usuario: rows.first['usuario'] as String,
      nome: rows.first['nome'] as String,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_chaveUsuario, logado.usuario);
    await prefs.setString(_chaveNome, logado.nome);
    return logado;
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_chaveUsuario);
    await prefs.remove(_chaveNome);
  }
}

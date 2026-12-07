import '../models/doador.dart';
import 'app_database.dart';
import 'doador_repository.dart';

/// Persistência real dos doadores no SQLite do aparelho.
class SqliteDoadorRepository implements DoadorRepository {
  SqliteDoadorRepository({AppDatabase? database})
      : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  @override
  Future<List<Doador>> listar() async {
    final db = await _database.database;
    final rows = await db.query('doadores', orderBy: 'nome COLLATE NOCASE');
    return rows.map(Doador.fromMap).toList();
  }

  @override
  Future<void> adicionar(Doador doador) async {
    final db = await _database.database;
    await db.insert('doadores', doador.toMap());
  }

  @override
  Future<void> atualizar(Doador doador) async {
    final db = await _database.database;
    await db.update(
      'doadores',
      doador.toMap(),
      where: 'id = ?',
      whereArgs: [doador.id],
    );
  }

  @override
  Future<void> remover(String id) async {
    final db = await _database.database;
    await db.delete('doadores', where: 'id = ?', whereArgs: [id]);
  }
}

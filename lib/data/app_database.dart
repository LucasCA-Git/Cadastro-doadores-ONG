import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'dart:convert';

import '../models/doador.dart';

/// Banco SQLite local do app (Android/iOS/desktop).
///
/// Tabelas:
/// - `usuarios`: voluntários que acessam o sistema
/// - `doadores`: cadastro persistente da ONG
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const usuarioPadrao = 'voluntario';
  static const senhaPadrao = 'santoangelus';

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _abrir();
    return _db!;
  }

  static String hashSenha(String senha) {
    return sha256.convert(utf8.encode(senha)).toString();
  }

  Future<Database> _abrir() async {
    final diretorio = await getDatabasesPath();
    final caminho = p.join(diretorio, 'santo_angelus.db');

    return openDatabase(
      caminho,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE usuarios (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            usuario TEXT NOT NULL UNIQUE,
            senha_hash TEXT NOT NULL,
            nome TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE doadores (
            id TEXT PRIMARY KEY,
            nome TEXT NOT NULL,
            telefone TEXT NOT NULL,
            email TEXT,
            endereco TEXT,
            tipo_doacao TEXT NOT NULL,
            frequencia TEXT NOT NULL,
            valor_estimado REAL,
            ativo INTEGER NOT NULL DEFAULT 1,
            observacoes TEXT,
            data_cadastro TEXT NOT NULL
          )
        ''');

        await db.insert('usuarios', {
          'usuario': usuarioPadrao,
          'senha_hash': hashSenha(senhaPadrao),
          'nome': 'Voluntário Santo Angelus',
        });

        for (final doador in _doadoresIniciais) {
          await db.insert('doadores', doador.toMap());
        }
      },
    );
  }

  static final List<Doador> _doadoresIniciais = [
    Doador(
      id: '1',
      nome: 'Maria de Fátima Souza',
      telefone: '(81) 99999-1111',
      email: 'maria.fatima@example.com',
      tipoDoacao: TipoDoacao.financeira,
      frequencia: FrequenciaDoacao.mensal,
      valorEstimado: 50,
      observacoes: 'Apoia o Colo de Mãe.',
    ),
    Doador(
      id: '2',
      nome: 'Supermercado Bom Preço',
      telefone: '(81) 98888-2222',
      tipoDoacao: TipoDoacao.itensBens,
      frequencia: FrequenciaDoacao.mensal,
      observacoes: 'Doa alimentos para a Sopa Santa Dulce e São Francisco.',
    ),
    Doador(
      id: '3',
      nome: 'João Pedro Alves',
      telefone: '(81) 97777-3333',
      tipoDoacao: TipoDoacao.servicosVoluntariado,
      frequencia: FrequenciaDoacao.unica,
      ativo: false,
      observacoes: 'Ajudou na reforma do espaço do Caminhando na Fé.',
    ),
  ];
}

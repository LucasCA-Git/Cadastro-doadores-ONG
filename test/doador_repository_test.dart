import 'package:flutter_test/flutter_test.dart';
import 'package:santo_angelus_doadores/data/doador_repository.dart';
import 'package:santo_angelus_doadores/models/doador.dart';
import 'package:santo_angelus_doadores/providers/doadores_provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() {
    final anterior = SharedPreferencesAsyncPlatform.instance;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    addTearDown(() => SharedPreferencesAsyncPlatform.instance = anterior);
  });

  test('grava, reabre, edita e remove cadastros', () async {
    final repositorio = LocalDoadorRepository();
    final cadastro = DateTime(2026, 1, 2);
    final doador = Doador(
      id: 'teste',
      nome: 'Pessoa de teste',
      telefone: '(00) 90000-0000',
      email: 'teste@example.com',
      valorEstimado: 125.5,
      tipoDoacao: TipoDoacao.financeira,
      frequencia: FrequenciaDoacao.mensal,
      dataCadastro: cadastro,
    );
    await repositorio.adicionar(doador);

    final reaberto = LocalDoadorRepository();
    final salvo =
        (await reaberto.listar()).singleWhere((d) => d.id == doador.id);
    expect(salvo.toJson(), doador.toJson());

    await reaberto.atualizar(Doador(
      id: salvo.id,
      nome: salvo.nome,
      telefone: salvo.telefone,
      tipoDoacao: salvo.tipoDoacao,
      frequencia: salvo.frequencia,
      dataCadastro: salvo.dataCadastro,
    ));
    final atualizados = await LocalDoadorRepository().listar();
    final editado = atualizados.singleWhere((d) => d.id == doador.id);
    expect(editado.email, isNull);
    expect(editado.valorEstimado, isNull);
    expect(editado.dataCadastro, cadastro);

    for (final registro in atualizados) {
      await reaberto.remover(registro.id);
    }
    expect(await LocalDoadorRepository().listar(), isEmpty);
  });

  test('combina busca por contato ou nome com situação e tipo', () async {
    final provider = DoadoresProvider(LocalDoadorRepository());
    await provider.carregar();
    addTearDown(provider.dispose);

    expect(provider.filtrar(' joao ', ativo: false).single.id, '3');
    expect(provider.filtrar('joao', ativo: true), isEmpty);
    expect(provider.filtrar('(00) 90000-0001').single.id, '1');
    expect(provider.filtrar('maria.fatima@EXAMPLE.COM').single.id, '1');
    expect(provider.filtrar('', tipo: TipoDoacao.itensBens).single.id, '2');
  });
}

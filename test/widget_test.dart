import 'package:flutter_test/flutter_test.dart';

import 'package:santo_angelus_doadores/models/doador.dart';

void main() {
  test('Doador persiste e reconstitui os campos no mapa do SQLite', () {
    final original = Doador(
      id: '42',
      nome: 'Ana',
      telefone: '(81) 90000-0000',
      email: 'ana@example.com',
      tipoDoacao: TipoDoacao.financeira,
      frequencia: FrequenciaDoacao.mensal,
      valorEstimado: 25.5,
    );

    final restaurado = Doador.fromMap(original.toMap());

    expect(restaurado.id, original.id);
    expect(restaurado.nome, original.nome);
    expect(restaurado.telefone, original.telefone);
    expect(restaurado.email, original.email);
    expect(restaurado.tipoDoacao, original.tipoDoacao);
    expect(restaurado.frequencia, original.frequencia);
    expect(restaurado.valorEstimado, original.valorEstimado);
    expect(restaurado.ativo, isTrue);
  });
}

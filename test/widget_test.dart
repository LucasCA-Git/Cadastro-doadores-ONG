import 'package:flutter_test/flutter_test.dart';
import 'package:santo_angelus_doadores/core/formatters.dart';
import 'package:santo_angelus_doadores/models/dashboard.dart';
import 'package:santo_angelus_doadores/models/doacao.dart';
import 'package:santo_angelus_doadores/models/doador.dart';

void main() {
  group('formatters', () {
    test('lê valores digitados em formato brasileiro e americano', () {
      expect(lerValorDigitado('1.234,56'), 1234.56);
      expect(lerValorDigitado('150,75'), 150.75);
      expect(lerValorDigitado('150.75'), 150.75);
      expect(lerValorDigitado(r'R$ 50'), 50);
      expect(lerValorDigitado(''), isNull);
    });

    test('formata telefone normalizado pela API', () {
      expect(formatarTelefone('5581999991111'), '(81) 99999-1111');
      expect(formatarTelefone('558133334444'), '(81) 3333-4444');
    });

    test('aceita decimal da API como texto ou número', () {
      expect(lerDecimal('150.75'), 150.75);
      expect(lerDecimal(20), 20.0);
      expect(lerDecimal(null), isNull);
    });
  });

  test('Doador converte de/para JSON da API', () {
    final d = Doador.fromJson({
      'id': 'abc',
      'nome': 'Maria',
      'telefone': '5581999991111',
      'tipoDoacao': 'ITENS_BENS',
      'frequencia': 'SEMANAL',
      'valorEstimado': '50.00',
      'ativo': true,
      'consentimentoWhatsapp': true,
      'origem': 'GOOGLE_FORMS',
      'dataCadastro': '2026-12-01T10:00:00.000Z',
    });
    expect(d.tipoDoacao, TipoDoacao.itensBens);
    expect(d.frequencia, FrequenciaDoacao.semanal);
    expect(d.valorEstimado, 50);
    expect(d.veioDoFormulario, isTrue);
    expect(d.toJson()['tipoDoacao'], 'ITENS_BENS');
    expect(d.toJson()['frequencia'], 'SEMANAL');
  });

  test('Doacao lê doador, evento e status', () {
    final x = Doacao.fromJson({
      'id': '1',
      'doadorId': 'd1',
      'doador': {'id': 'd1', 'nome': 'Ana', 'telefone': '5581966664444'},
      'evento': {'id': 'e1', 'nome': 'Domingo da Misericórdia'},
      'tipo': 'FINANCEIRA',
      'valor': '160',
      'formaPagamento': 'PIX',
      'dataDoacao': '2026-12-01T10:00:00.000Z',
      'status': 'CONFIRMADA',
    });
    expect(x.doador.nome, 'Ana');
    expect(x.evento?.nome, 'Domingo da Misericórdia');
    expect(x.status, StatusDoacao.confirmada);
    expect(x.formaPagamento, FormaPagamento.pix);
    expect(x.valor, 160);
  });

  test('Dashboard lê a resposta de /api/dashboard', () {
    final d = Dashboard.fromJson({
      'periodo': {'de': '2025-12-11T00:00:00.000Z', 'ate': '2026-12-11T23:59:59.000Z', 'agrupamento': 'mes'},
      'totais': {
        'arrecadado': 1620,
        'quantidade': 75,
        'doadoresUnicos': 3,
        'ticketMedio': 21.6,
        'novosCadastros': 5,
        'primeirasDoacoes': 0,
      },
      'serie': [
        {'periodo': '2026-11-01T00:00:00.000Z', 'valor': 130, 'quantidade': 6},
      ],
      'porTipo': [
        {'tipo': 'FINANCEIRA', 'quantidade': 63, 'valor': 1620},
      ],
      'porStatus': [
        {'status': 'PENDENTE', 'quantidade': 3, 'valor': 70},
      ],
      'topDoadores': [
        {'doadorId': 'x', 'nome': 'Ana', 'quantidade': 51, 'valor': 1020},
      ],
      'doadoresSemDoar': [
        {'id': 'y', 'nome': 'Carlos', 'telefone': '5581955555555', 'frequencia': 'ANUAL', 'ultima': null},
      ],
      'diasAlertaInatividade': 45,
    });
    expect(d.arrecadado, 1620);
    expect(d.serie.single.quantidade, 6);
    expect(d.porTipo[TipoDoacao.financeira]!.$1, 63);
    expect(d.porStatus[StatusDoacao.pendente]!.$2, 70);
    expect(d.topDoadores.single.nome, 'Ana');
    expect(d.doadoresSemDoar.single.frequencia, FrequenciaDoacao.anual);
  });
}

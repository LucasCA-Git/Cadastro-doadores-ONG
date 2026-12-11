import 'package:intl/intl.dart';

final _moeda = NumberFormat.currency(locale: 'pt_BR', symbol: r'R$');
final _data = DateFormat('dd/MM/yyyy');
final _dataHora = DateFormat('dd/MM/yyyy HH:mm');

String formatarMoeda(num? valor) => _moeda.format(valor ?? 0);
String formatarData(DateTime? data) =>
    data == null ? '—' : _data.format(data.toLocal());
String formatarDataHora(DateTime? data) =>
    data == null ? '—' : _dataHora.format(data.toLocal());

/// A API devolve valores DECIMAL como texto ("150.75"); aceita número ou texto.
double? lerDecimal(dynamic valor) {
  if (valor == null) return null;
  if (valor is num) return valor.toDouble();
  return double.tryParse(valor.toString());
}

DateTime? lerData(dynamic valor) =>
    valor == null ? null : DateTime.tryParse(valor.toString());

/// Exibe 5581999991111 como (81) 99999-1111.
String formatarTelefone(String telefone) {
  final d = telefone.replaceAll(RegExp(r'\D'), '');
  final local = d.startsWith('55') && d.length >= 12 ? d.substring(2) : d;
  if (local.length == 11) {
    return '(${local.substring(0, 2)}) ${local.substring(2, 7)}-${local.substring(7)}';
  }
  if (local.length == 10) {
    return '(${local.substring(0, 2)}) ${local.substring(2, 6)}-${local.substring(6)}';
  }
  return telefone;
}

/// Lê um valor digitado pelo usuário: aceita "1.234,56", "150,75" e "150.75".
double? lerValorDigitado(String texto) {
  var t = texto.trim().replaceAll(RegExp(r'[^\d,.]'), '');
  if (t.contains(',')) t = t.replaceAll('.', '').replaceAll(',', '.');
  return t.isEmpty ? null : double.tryParse(t);
}

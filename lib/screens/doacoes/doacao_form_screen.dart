import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../models/doacao.dart';
import '../../models/doador.dart';
import '../../models/evento.dart';
import '../../providers/doacoes_provider.dart';
import '../../providers/doadores_provider.dart';
import '../../providers/eventos_provider.dart';

/// Registro de uma doação: quem doou, quando, o quê e por qual meio.
class DoacaoFormScreen extends StatefulWidget {
  const DoacaoFormScreen({super.key, this.doadorInicial, this.eventoInicial});

  final Doador? doadorInicial;
  final Evento? eventoInicial;

  @override
  State<DoacaoFormScreen> createState() => _DoacaoFormScreenState();
}

class _DoacaoFormScreenState extends State<DoacaoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _valor = TextEditingController();
  final _itens = TextEditingController();
  final _obs = TextEditingController();

  Doador? _doador;
  String? _eventoId;
  TipoDoacao _tipo = TipoDoacao.financeira;
  FormaPagamento? _forma = FormaPagamento.pix;
  DateTime _data = DateTime.now();
  bool _jaRecebida = false;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _doador = widget.doadorInicial;
    _eventoId = widget.eventoInicial?.id;
    if (_doador != null) _tipo = _doador!.tipoDoacao;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final eventos = context.read<EventosProvider>();
      if (eventos.eventos.isEmpty) eventos.carregar();
      final doadores = context.read<DoadoresProvider>();
      if (doadores.totalDoadores == 0) doadores.carregar();
    });
  }

  @override
  void dispose() {
    _valor.dispose();
    _itens.dispose();
    _obs.dispose();
    super.dispose();
  }

  double? get _valorNumerico => lerValorDigitado(_valor.text);

  Future<void> _escolherData() async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (escolhida != null) setState(() => _data = escolhida);
  }

  Future<void> _salvar() async {
    if (_doador == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Escolha o doador.')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    setState(() => _salvando = true);
    try {
      // Meio-dia local evita que o fuso mude o dia ao converter para UTC.
      final data = DateTime(_data.year, _data.month, _data.day, 12);
      await context.read<DoacoesProvider>().repo.criar(
            doadorId: _doador!.id,
            eventoId: _eventoId,
            tipo: _tipo,
            valor: _tipo == TipoDoacao.financeira ? _valorNumerico : null,
            descricaoItens: _tipo == TipoDoacao.financeira ? null : _itens.text.trim(),
            formaPagamento: _tipo == TipoDoacao.financeira ? _forma : null,
            dataDoacao: data,
            observacoes: _obs.text.trim(),
            confirmar: _jaRecebida,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final doadores = context.watch<DoadoresProvider>().doadores.where((d) => d.ativo).toList();
    final eventos = context
        .watch<EventosProvider>()
        .eventos
        .where((e) => e.status != StatusEvento.cancelado)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Registrar doação')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Autocomplete<Doador>(
              initialValue: TextEditingValue(text: _doador?.nome ?? ''),
              displayStringForOption: (d) => d.nome,
              optionsBuilder: (v) {
                final termo = v.text.toLowerCase().trim();
                if (termo.isEmpty) return doadores.take(20);
                return doadores.where((d) =>
                    d.nome.toLowerCase().contains(termo) || d.telefone.contains(termo));
              },
              onSelected: (d) => setState(() {
                _doador = d;
                _tipo = d.tipoDoacao;
              }),
              fieldViewBuilder: (context, controller, foco, onSubmit) => TextFormField(
                controller: controller,
                focusNode: foco,
                decoration: const InputDecoration(
                  labelText: 'Doador *',
                  prefixIcon: Icon(Icons.search),
                ),
                onChanged: (_) {
                  if (_doador != null && controller.text != _doador!.nome) {
                    setState(() => _doador = null);
                  }
                },
                validator: (_) => _doador == null ? 'Escolha um doador da lista' : null,
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: _escolherData,
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Data da doação *'),
                child: Row(
                  children: [
                    Expanded(child: Text(formatarData(_data))),
                    const Icon(Icons.calendar_today, size: 18),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<TipoDoacao>(
              value: _tipo,
              decoration: const InputDecoration(labelText: 'Tipo'),
              items: TipoDoacao.values
                  .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                  .toList(),
              onChanged: (v) => setState(() => _tipo = v ?? _tipo),
            ),
            const SizedBox(height: 14),
            if (_tipo == TipoDoacao.financeira) ...[
              TextFormField(
                controller: _valor,
                decoration: const InputDecoration(labelText: r'Valor (R$) *'),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (_) => (_valorNumerico ?? 0) <= 0 ? 'Informe um valor maior que zero' : null,
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<FormaPagamento>(
                value: _forma,
                decoration: const InputDecoration(labelText: 'Forma de pagamento'),
                items: FormaPagamento.values
                    .map((f) => DropdownMenuItem(value: f, child: Text(f.label)))
                    .toList(),
                onChanged: (v) => setState(() => _forma = v),
              ),
            ] else
              TextFormField(
                controller: _itens,
                decoration: InputDecoration(
                  labelText: _tipo == TipoDoacao.itensBens
                      ? 'Itens doados *'
                      : 'Serviço prestado',
                  hintText: _tipo == TipoDoacao.itensBens ? 'Ex.: 3 cestas básicas, 20 kg de arroz' : null,
                ),
                maxLines: 2,
                validator: (v) => _tipo == TipoDoacao.itensBens && (v == null || v.trim().isEmpty)
                    ? 'Descreva os itens'
                    : null,
              ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String?>(
              value: _eventoId,
              decoration: const InputDecoration(labelText: 'Evento (opcional)'),
              items: [
                const DropdownMenuItem<String?>(value: null, child: Text('Nenhum')),
                ...eventos.map((e) => DropdownMenuItem<String?>(value: e.id, child: Text(e.nome))),
              ],
              onChanged: (v) => setState(() => _eventoId = v),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _obs,
              decoration: const InputDecoration(labelText: 'Observações'),
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Já recebida (confirmar agora)'),
              subtitle: const Text(
                'Desligado: fica pendente até alguém conferir o recebimento.',
                style: TextStyle(color: AppColors.textMuted),
              ),
              value: _jaRecebida,
              onChanged: (v) => setState(() => _jaRecebida = v),
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _salvando ? null : _salvar,
              icon: const Icon(Icons.save),
              label: Text(_salvando ? 'Salvando...' : 'Registrar'),
            ),
          ],
        ),
      ),
    );
  }
}

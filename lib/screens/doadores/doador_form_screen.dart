import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/doador.dart';
import '../../providers/doadores_provider.dart';

/// Formulário de cadastro/edição de doador.
///
/// Se [doador] for informado, o formulário abre em modo de edição;
/// caso contrário, cria um novo registro.
class DoadorFormScreen extends StatefulWidget {
  const DoadorFormScreen({super.key, this.doador});

  final Doador? doador;

  @override
  State<DoadorFormScreen> createState() => _DoadorFormScreenState();
}

class _DoadorFormScreenState extends State<DoadorFormScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nomeController;
  late final TextEditingController _telefoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _enderecoController;
  late final TextEditingController _valorController;
  late final TextEditingController _observacoesController;

  late TipoDoacao _tipoDoacao;
  late FrequenciaDoacao _frequencia;
  late bool _ativo;

  bool _salvando = false;

  bool get _editando => widget.doador != null;

  @override
  void initState() {
    super.initState();
    final doador = widget.doador;
    _nomeController = TextEditingController(text: doador?.nome ?? '');
    _telefoneController = TextEditingController(text: doador?.telefone ?? '');
    _emailController = TextEditingController(text: doador?.email ?? '');
    _enderecoController = TextEditingController(text: doador?.endereco ?? '');
    _valorController = TextEditingController(
      text: doador?.valorEstimado?.toString().replaceAll('.', ',') ?? '',
    );
    _observacoesController =
        TextEditingController(text: doador?.observacoes ?? '');
    _tipoDoacao = doador?.tipoDoacao ?? TipoDoacao.financeira;
    _frequencia = doador?.frequencia ?? FrequenciaDoacao.mensal;
    _ativo = doador?.ativo ?? true;
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _telefoneController.dispose();
    _emailController.dispose();
    _enderecoController.dispose();
    _valorController.dispose();
    _observacoesController.dispose();
    super.dispose();
  }

  Future<void> _salvar() async {
    if (_salvando || !_formKey.currentState!.validate()) return;

    setState(() => _salvando = true);
    final provider = context.read<DoadoresProvider>();

    final original = widget.doador;
    final doador = Doador(
      id: original?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      dataCadastro: original?.dataCadastro,
      nome: _nomeController.text.trim(),
      telefone: _telefoneController.text.trim(),
      email: _opcional(_emailController),
      endereco: _opcional(_enderecoController),
      tipoDoacao: _tipoDoacao,
      frequencia: _frequencia,
      valorEstimado: _lerValor(_valorController.text),
      ativo: _ativo,
      observacoes: _opcional(_observacoesController),
    );
    try {
      if (_editando) {
        await provider.atualizar(doador);
      } else {
        await provider.adicionar(doador);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _salvando = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Falha ao salvar. Tente novamente.')),
      );
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content:
              Text(_editando ? 'Alterações salvas.' : 'Doador cadastrado.')),
    );
    Navigator.of(context).pop();
  }

  String? _opcional(TextEditingController controller) {
    final texto = controller.text.trim();
    return texto.isEmpty ? null : texto;
  }

  double? _lerValor(String valor) {
    final texto = valor.trim();
    if (!RegExp(r'^(?:\d+(?:[.,]\d{1,2})?|\d{1,3}(?:\.\d{3})+,\d{1,2})$')
        .hasMatch(texto)) {
      return null;
    }
    final decimal = texto.contains(',') ? texto.replaceAll('.', '') : texto;
    final numero = double.tryParse(decimal.replaceAll(',', '.'));
    return numero != null && numero.isFinite ? numero : null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_editando ? 'Editar doador' : 'Novo doador'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.symmetric(
            horizontal: ((MediaQuery.sizeOf(context).width - 680) / 2)
                .clamp(16.0, double.infinity)
                .toDouble(),
            vertical: 24,
          ),
          children: [
            TextFormField(
              controller: _nomeController,
              decoration: const InputDecoration(labelText: 'Nome completo *'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Informe o nome do doador'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _telefoneController,
              decoration: const InputDecoration(
                labelText: 'Telefone / WhatsApp *',
              ),
              keyboardType: TextInputType.phone,
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Informe um telefone de contato'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _emailController,
              decoration: const InputDecoration(labelText: 'E-mail'),
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                final email = value?.trim() ?? '';
                if (email.isEmpty ||
                    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
                  return null;
                }
                return 'Informe um e-mail válido';
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _enderecoController,
              decoration: const InputDecoration(labelText: 'Endereço'),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<TipoDoacao>(
              initialValue: _tipoDoacao,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Tipo de doação'),
              items: TipoDoacao.values
                  .map((tipo) => DropdownMenuItem(
                        value: tipo,
                        child: Text(tipo.label),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _tipoDoacao = value);
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<FrequenciaDoacao>(
              initialValue: _frequencia,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Frequência'),
              items: FrequenciaDoacao.values
                  .map((freq) => DropdownMenuItem(
                        value: freq,
                        child: Text(freq.label),
                      ))
                  .toList(),
              onChanged: (value) {
                if (value != null) setState(() => _frequencia = value);
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _valorController,
              decoration: const InputDecoration(
                labelText: 'Valor estimado (R\$) — opcional',
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (value) {
                if (value == null ||
                    value.trim().isEmpty ||
                    _lerValor(value) != null) {
                  return null;
                }
                return 'Informe um valor como 50,00';
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _observacoesController,
              decoration: const InputDecoration(labelText: 'Observações'),
              maxLines: 3,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Doador ativo'),
              value: _ativo,
              onChanged: (value) => setState(() => _ativo = value),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _salvando ? null : _salvar,
                icon: _salvando
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label:
                    Text(_editando ? 'Salvar alterações' : 'Cadastrar doador'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../data/doador_repository.dart';
import '../../models/doador.dart';
import '../../providers/auth_provider.dart';
import '../../providers/doadores_provider.dart';
import '../doacoes/doacao_form_screen.dart';
import 'doador_form_screen.dart';

/// Tela de detalhe de um doador: dados, resumo das doações e atalhos.
class DoadorDetailScreen extends StatelessWidget {
  const DoadorDetailScreen({super.key, required this.doadorId});

  final String doadorId;

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DoadoresProvider>();
    final doador = provider.buscarPorId(doadorId);

    if (doador == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Doador')),
        body: const Center(child: Text('Este doador não existe mais.')),
      );
    }

    final formatoData = DateFormat('dd/MM/yyyy');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Doador'),
        actions: [
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => DoadorFormScreen(doador: doador),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Inativar',
            icon: const Icon(Icons.person_off_outlined),
            onPressed: () => _confirmarRemocao(context, provider, doador.id),
          ),
        ],
      ),
      floatingActionButton: doador.ativo
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => DoacaoFormScreen(doadorInicial: doador),
              )),
              icon: const Icon(Icons.add),
              label: const Text('Registrar doação'),
            )
          : null,
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        children: [
          _CabecalhoDoador(doador: doador),
          _ResumoDoacoes(doadorId: doador.id, repository: provider.repository),
          _LembretesDoador(doador: doador, provider: provider),
          const SizedBox(height: 6),
          _InfoTile(
            icone: Icons.phone,
            titulo: 'Telefone / WhatsApp',
            valor: '${formatarTelefone(doador.telefone)}'
                '${doador.consentimentoWhatsapp ? ' · autoriza convites' : ' · sem autorização para convites'}',
          ),
          _InfoTile(icone: Icons.email_outlined, titulo: 'E-mail', valor: doador.email),
          _InfoTile(
            icone: Icons.location_on_outlined,
            titulo: 'Endereço',
            valor: doador.endereco,
          ),
          _InfoTile(
            icone: Icons.volunteer_activism,
            titulo: 'Tipo de doação',
            valor: doador.tipoDoacao.label,
          ),
          _InfoTile(
            icone: Icons.repeat,
            titulo: 'Frequência',
            valor: doador.frequencia.label,
          ),
          if (doador.valorEstimado != null)
            _InfoTile(
              icone: Icons.attach_money,
              titulo: 'Valor estimado',
              valor: formatarMoeda(doador.valorEstimado),
            ),
          _InfoTile(
            icone: Icons.event,
            titulo: 'Cadastrado em',
            valor: '${formatoData.format(doador.dataCadastro)}'
                '${doador.veioDoFormulario ? ' · via Google Forms' : ''}',
          ),
          if (doador.observacoes != null && doador.observacoes!.isNotEmpty)
            _InfoTile(
              icone: Icons.notes,
              titulo: 'Observações',
              valor: doador.observacoes,
            ),
        ],
      ),
    );
  }

  Future<void> _confirmarRemocao(
    BuildContext context,
    DoadoresProvider provider,
    String id,
  ) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Inativar doador'),
        content: const Text(
          'O doador deixa de receber convites, mas o histórico de doações é mantido. '
          'Você pode reativá-lo editando o cadastro.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Inativar'),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      await provider.remover(id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icone, required this.titulo, this.valor});

  final IconData icone;
  final String titulo;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    if (valor == null || valor!.isEmpty) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Icon(icone, color: AppColors.primary),
        title: Text(titulo, style: const TextStyle(fontSize: 12)),
        subtitle: Text(
          valor!,
          style: const TextStyle(fontSize: 15, color: AppColors.textDark),
        ),
      ),
    );
  }
}


/// Primeira e última doação, total e periodicidade observada (vindos da API).
class _ResumoDoacoes extends StatelessWidget {
  const _ResumoDoacoes({required this.doadorId, required this.repository});

  final String doadorId;
  final DoadorRepository repository;

  @override
  Widget build(BuildContext context) {
    final repo = repository;
    if (repo is! ApiDoadorRepository) return const SizedBox.shrink();

    return FutureBuilder<ResumoDoador>(
      future: repo.resumo(doadorId),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const LinearProgressIndicator();
        }
        if (snap.hasError) {
          return Text('Não foi possível carregar as doações: ${snap.error}',
              style: const TextStyle(color: AppColors.danger));
        }
        final r = snap.data!;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Doações', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 24,
                  runSpacing: 10,
                  children: [
                    _Numero('Total doado', formatarMoeda(r.totalDoado)),
                    _Numero('Doações confirmadas', '${r.quantidade}'),
                    _Numero('Primeira doação', formatarData(r.primeiraDoacao)),
                    _Numero('Última doação', formatarData(r.ultimaDoacao)),
                    _Numero('Periodicidade real', r.periodicidadeLabel),
                    if (r.pendentes > 0) _Numero('Pendentes', '${r.pendentes}'),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Numero extends StatelessWidget {
  const _Numero(this.titulo, this.valor);

  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(titulo, style: Theme.of(context).textTheme.bodySmall),
        Text(valor, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
      ],
    );
  }
}


/// Próximo lembrete automático e troca de frequência aprovada pelo admin.
class _LembretesDoador extends StatelessWidget {
  const _LembretesDoador({required this.doador, required this.provider});

  final Doador doador;
  final DoadoresProvider provider;

  @override
  Widget build(BuildContext context) {
    final repo = provider.repository;
    if (repo is! ApiDoadorRepository) return const SizedBox.shrink();
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    final String situacao;
    if (doador.frequencia == FrequenciaDoacao.unica) {
      situacao = 'Doação única: não recebe lembretes.';
    } else if (!doador.ativo || !doador.consentimentoWhatsapp) {
      situacao = 'Não recebe lembretes (inativo ou sem autorização de WhatsApp).';
    } else if (doador.proximoLembrete == null) {
      situacao = 'A contagem começa na primeira doação confirmada.';
    } else {
      situacao = 'Próximo lembrete: ${formatarData(doador.proximoLembrete)}';
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                child: Text('Lembrete ${doador.frequencia.label.toLowerCase()}',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              if (doador.frequencia != FrequenciaDoacao.unica)
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(doador.lembreteAutomatico
                      ? 'Envio automático'
                      : 'Precisa de aprovação'),
                ),
            ]),
            const SizedBox(height: 6),
            Text(situacao),
            if (isAdmin) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final mudou = await showDialog<bool>(
                    context: context,
                    builder: (_) => _DialogoFrequencia(doador: doador, repo: repo),
                  );
                  if (mudou == true) await provider.carregar();
                },
                icon: const Icon(Icons.edit_calendar),
                label: const Text('Alterar frequência / envio'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// O admin escolhe a nova frequência, vê as novas datas e aprova.
class _DialogoFrequencia extends StatefulWidget {
  const _DialogoFrequencia({required this.doador, required this.repo});

  final Doador doador;
  final ApiDoadorRepository repo;

  @override
  State<_DialogoFrequencia> createState() => _DialogoFrequenciaState();
}

class _DialogoFrequenciaState extends State<_DialogoFrequencia> {
  late FrequenciaDoacao _frequencia = widget.doador.frequencia;
  late bool _automatico = widget.doador.lembreteAutomatico;
  late Future<AgendaDoador> _previa = _buscar();
  bool _salvando = false;

  Future<AgendaDoador> _buscar() => widget.repo.agenda(widget.doador.id, _frequencia);

  Future<void> _aprovar() async {
    setState(() => _salvando = true);
    try {
      await widget.repo.alterarFrequencia(
        widget.doador.id,
        _frequencia,
        lembreteAutomatico: _automatico,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Frequência de ${widget.doador.nome.split(' ').first}'),
      content: SizedBox(
        width: 380,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<FrequenciaDoacao>(
              value: _frequencia,
              decoration: const InputDecoration(labelText: 'Nova frequência'),
              items: FrequenciaDoacao.values
                  .map((f) => DropdownMenuItem(value: f, child: Text(f.label)))
                  .toList(),
              onChanged: (v) => setState(() {
                _frequencia = v!;
                _previa = _buscar();
              }),
            ),
            const SizedBox(height: 12),
            FutureBuilder<AgendaDoador>(
              future: _previa,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const LinearProgressIndicator();
                }
                if (snap.hasError) {
                  return Text('${snap.error}',
                      style: const TextStyle(color: AppColors.danger));
                }
                final a = snap.data!;
                if (_frequencia == FrequenciaDoacao.unica) {
                  return const Text('Com doação única, os lembretes param.');
                }
                if (a.ultimaDoacao == null) {
                  return const Text(
                      'Ainda sem doação confirmada: a contagem começa na primeira.');
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Última doação: ${formatarData(a.ultimaDoacao)}'),
                    Text('Lembrete atual: ${formatarData(a.proximoLembreteAtual)}'),
                    Text(
                      a.atrasado
                          ? 'Com a nova frequência ele já está no prazo: o lembrete sai na próxima verificação.'
                          : 'Novo lembrete: ${formatarData(a.proximoLembreteNovo)}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    if (a.proximasDatas.isNotEmpty)
                      Text(
                        'Seguintes: ${a.proximasDatas.map(formatarData).join(', ')}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    if (!a.podeReceber)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Text(
                          'Atenção: o doador está inativo ou sem autorização de WhatsApp.',
                          style: TextStyle(color: Colors.orange),
                        ),
                      ),
                  ],
                );
              },
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Enviar automaticamente'),
              subtitle: const Text('Sem precisar aprovar cada lembrete.'),
              value: _automatico,
              onChanged: (v) => setState(() => _automatico = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _salvando ? null : () => Navigator.pop(context, false),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: _salvando ? null : _aprovar,
          child: Text(_salvando ? 'Salvando...' : 'Aprovar'),
        ),
      ],
    );
  }
}

/// Cabeçalho com a inicial, o nome e o status do doador.
class _CabecalhoDoador extends StatelessWidget {
  const _CabecalhoDoador({required this.doador});

  final Doador doador;

  @override
  Widget build(BuildContext context) {
    final corStatus = doador.ativo ? AppColors.success : AppColors.danger;
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 20),
      child: Column(
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: AppColors.primary.withOpacity(0.12),
            foregroundColor: AppColors.primary,
            child: Text(
              doador.nome.isNotEmpty ? doador.nome[0].toUpperCase() : '?',
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            doador.nome,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: corStatus.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              doador.ativo ? 'Ativo' : 'Inativo',
              style: TextStyle(fontWeight: FontWeight.w600, color: corStatus),
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../data/api_repositories.dart';
import '../../models/lembrete.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/status_chip.dart';
import '../doadores/doador_detail_screen.dart';

/// Lembretes de doação recorrente: fila de aprovação do admin e histórico.
///
/// A automação da API calcula, para cada doador, a data do próximo lembrete
/// (última doação confirmada + frequência escolhida). Quando a data chega,
/// o lembrete aparece aqui para aprovação, ou é enviado direto se o admin
/// já aprovou o envio automático daquele doador.
class LembretesScreen extends StatefulWidget {
  const LembretesScreen({super.key});

  @override
  State<LembretesScreen> createState() => _LembretesScreenState();
}

class _LembretesScreenState extends State<LembretesScreen> {
  late final LembreteRepository _repo = context.read<LembreteRepository>();
  StatusLembrete? _filtro = StatusLembrete.aguardandoAprovacao;
  List<Lembrete> _itens = [];
  bool _carregando = true;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    setState(() => _carregando = true);
    try {
      final itens = await _repo.listar(status: _filtro);
      if (!mounted) return;
      setState(() {
        _itens = itens;
        _erro = null;
      });
    } catch (e) {
      if (mounted) setState(() => _erro = e.toString());
    }
    if (mounted) setState(() => _carregando = false);
  }

  Future<void> _acao(Future<void> Function() f, String sucesso) async {
    try {
      await f();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(sucesso)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
    await _carregar();
  }

  Future<void> _aprovarTodos() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Aprovar todos?'),
        content: Text('${_itens.length} lembrete(s) serão enviados pelo WhatsApp.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Voltar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Aprovar')),
        ],
      ),
    );
    if (ok != true) return;
    await _acao(() async {
      await _repo.aprovarTodos();
    }, 'Lembretes aprovados e enviados para a fila.');
  }

  Future<void> _rodarAutomacao() async {
    await _acao(() async {
      final r = await _repo.executarAutomacao();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          '${r['lembretesGerados'] ?? 0} lembrete(s) gerado(s), '
          '${r['lembretesEnviados'] ?? 0} enviado(s), '
          '${r['eventosDisparados'] ?? 0} evento(s) disparado(s).',
        ),
      ));
    }, 'Automação executada.');
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final aguardando = _filtro == StatusLembrete.aguardandoAprovacao;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Lembretes de doação'),
        actions: [
          if (isAdmin)
            IconButton(
              tooltip: 'Verificar agora',
              icon: const Icon(Icons.play_circle_outline),
              onPressed: _rodarAutomacao,
            ),
        ],
      ),
      floatingActionButton: isAdmin && aguardando && _itens.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _aprovarTodos,
              icon: const Icon(Icons.done_all),
              label: Text('Aprovar todos (${_itens.length})'),
            )
          : null,
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final s in <StatusLembrete?>[
                  StatusLembrete.aguardandoAprovacao,
                  StatusLembrete.aprovado,
                  StatusLembrete.enviado,
                  StatusLembrete.lido,
                  StatusLembrete.falhou,
                  StatusLembrete.ignorado,
                  null,
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s?.label ?? 'Todos'),
                      selected: _filtro == s,
                      onSelected: (_) {
                        setState(() => _filtro = s);
                        _carregar();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _carregar,
              child: _carregando
                  ? const Center(child: CircularProgressIndicator())
                  : _erro != null
                      ? ListView(children: [
                          Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(_erro!, style: const TextStyle(color: AppColors.danger)),
                          ),
                        ])
                      : _itens.isEmpty
                          ? ListView(children: [
                              Padding(
                                padding: const EdgeInsets.all(32),
                                child: Text(
                                  aguardando
                                      ? 'Nenhum lembrete aguardando aprovação.'
                                      : 'Nenhum lembrete aqui.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(color: AppColors.textMuted),
                                ),
                              ),
                            ])
                          : ListView.builder(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 88),
                              itemCount: _itens.length,
                              itemBuilder: (_, i) => _LembreteCard(
                                lembrete: _itens[i],
                                isAdmin: isAdmin,
                                onAprovar: () => _acao(
                                  () => _repo.aprovar(_itens[i].id),
                                  'Lembrete aprovado.',
                                ),
                                onIgnorar: () => _acao(
                                  () => _repo.ignorar(_itens[i].id),
                                  'Lembrete ignorado.',
                                ),
                              ),
                            ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LembreteCard extends StatelessWidget {
  const _LembreteCard({
    required this.lembrete,
    required this.isAdmin,
    required this.onAprovar,
    required this.onIgnorar,
  });

  final Lembrete lembrete;
  final bool isAdmin;
  final VoidCallback onAprovar;
  final VoidCallback onIgnorar;

  @override
  Widget build(BuildContext context) {
    final l = lembrete;
    final pendente = l.status == StatusLembrete.aguardandoAprovacao;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => DoadorDetailScreen(doadorId: l.doadorId),
                    )),
                    child: Text(
                      l.nomeDoador,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
                StatusChip(texto: l.status.label, cor: l.status.cor),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${l.frequencia.label} · previsto para ${formatarData(l.dataPrevista)}'
              ' · ${formatarTelefone(l.telefone)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (l.enviadoEm != null)
              Text('Enviado em ${formatarDataHora(l.enviadoEm)}',
                  style: Theme.of(context).textTheme.bodySmall),
            if (l.erro != null)
              Text(l.erro!, style: const TextStyle(color: AppColors.danger, fontSize: 12)),
            if (isAdmin && pendente)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(onPressed: onIgnorar, child: const Text('Ignorar')),
                  const SizedBox(width: 4),
                  ElevatedButton.icon(
                    onPressed: onAprovar,
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Aprovar envio'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

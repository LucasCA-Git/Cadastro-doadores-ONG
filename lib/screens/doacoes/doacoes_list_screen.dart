import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/doacao.dart';
import '../../providers/doacoes_provider.dart';
import '../../widgets/status_chip.dart';
import 'doacao_detail_screen.dart';
import 'doacao_form_screen.dart';

class DoacoesListScreen extends StatefulWidget {
  const DoacoesListScreen({super.key});

  @override
  State<DoacoesListScreen> createState() => _DoacoesListScreenState();
}

class _DoacoesListScreenState extends State<DoacoesListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<DoacoesProvider>().carregar(),
    );
  }

  Future<void> _abrir(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    if (mounted) context.read<DoacoesProvider>().carregar();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<DoacoesProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Doações')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrir(const DoacaoFormScreen()),
        icon: const Icon(Icons.add),
        label: const Text('Registrar doação'),
      ),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Todas'),
                  selected: p.filtroStatus == null,
                  onSelected: (_) => p.filtrar(null),
                ),
                for (final s in StatusDoacao.values) ...[
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(s.label),
                    selected: p.filtroStatus == s,
                    onSelected: (_) => p.filtrar(s),
                  ),
                ],
              ],
            ),
          ),
          if (p.carregando) const LinearProgressIndicator(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: p.carregar,
              child: p.erro != null
                  ? EstadoLista(
                      mensagem: p.erro!, erro: true, onTentarNovamente: p.carregar)
                  : p.doacoes.isEmpty && !p.carregando
                      ? const EstadoLista(mensagem: 'Nenhuma doação encontrada.')
                      : ListView.builder(
                          padding: const EdgeInsets.only(bottom: 88),
                          itemCount: p.doacoes.length + 1,
                          itemBuilder: (context, i) {
                            if (i == p.doacoes.length) {
                              return Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text(
                                  'Mostrando ${p.doacoes.length} de ${p.total}',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              );
                            }
                            final d = p.doacoes[i];
                            return Card(
                              child: ListTile(
                                onTap: () => _abrir(DoacaoDetailScreen(doacaoId: d.id)),
                                title: Text(d.doador.nome),
                                subtitle: Text(
                                  '${formatarData(d.dataDoacao)} · ${d.tipo.label}'
                                  '${d.evento != null ? ' · ${d.evento!.nome}' : ''}',
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(d.descricaoCurta,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 4),
                                    StatusChip(texto: d.status.label, cor: d.status.cor),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

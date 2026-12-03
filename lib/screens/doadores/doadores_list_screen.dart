import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/doador.dart';
import '../../providers/doadores_provider.dart';
import '../../widgets/doador_card.dart';
import 'doador_detail_screen.dart';
import 'doador_form_screen.dart';

class DoadoresListScreen extends StatefulWidget {
  const DoadoresListScreen({super.key});

  @override
  State<DoadoresListScreen> createState() => _DoadoresListScreenState();
}

class _DoadoresListScreenState extends State<DoadoresListScreen> {
  final _busca = TextEditingController();
  bool? _ativo;
  TipoDoacao? _tipo;

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  void _limparFiltros() {
    setState(() {
      _busca.clear();
      _ativo = null;
      _tipo = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DoadoresProvider>();
    final doadores = provider.filtrar(_busca.text, ativo: _ativo, tipo: _tipo);
    final filtrando =
        _busca.text.trim().isNotEmpty || _ativo != null || _tipo != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Doadores')),
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.add),
        label: const Text('Novo doador'),
        onPressed: provider.erroAoCarregar
            ? null
            : () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DoadorFormScreen()),
                ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _busca,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Nome, e-mail ou telefone',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final (status, rotulo) in [
                          (null, 'Todos'),
                          (true, 'Ativos'),
                          (false, 'Inativos'),
                        ])
                          ChoiceChip(
                            label: Text(rotulo),
                            selected: _ativo == status,
                            onSelected: (_) => setState(() => _ativo = status),
                          ),
                        PopupMenuButton<TipoDoacao>(
                          tooltip: 'Filtrar por tipo de doação',
                          initialValue: _tipo,
                          onSelected: (tipo) => setState(() => _tipo = tipo),
                          itemBuilder: (_) => TipoDoacao.values
                              .map((tipo) => PopupMenuItem(
                                    value: tipo,
                                    child: Text(tipo.label),
                                  ))
                              .toList(),
                          child: Chip(
                            avatar: const Icon(Icons.filter_list, size: 18),
                            label: Text(_tipo?.label ?? 'Tipo de doação'),
                          ),
                        ),
                        if (filtrando)
                          TextButton(
                            onPressed: _limparFiltros,
                            child: const Text('Limpar filtros'),
                          ),
                      ],
                    ),
                    if (!provider.carregando && !provider.erroAoCarregar) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        liveRegion: true,
                        child: Text(doadores.length == 1
                            ? '1 doador encontrado'
                            : '${doadores.length} doadores encontrados'),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(child: _conteudo(provider, doadores, filtrando)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _conteudo(
    DoadoresProvider provider,
    List<Doador> doadores,
    bool filtrando,
  ) {
    if (provider.carregando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (provider.erroAoCarregar) {
      return Center(
        child: TextButton.icon(
          onPressed: provider.carregar,
          icon: const Icon(Icons.refresh),
          label: const Text('Falha ao carregar. Tentar novamente'),
        ),
      );
    }
    if (doadores.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            filtrando
                ? 'Nenhum doador corresponde aos filtros.'
                : 'Nenhum doador cadastrado. Use “Novo doador” para começar.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 90, top: 4),
      itemCount: doadores.length,
      itemBuilder: (context, index) {
        final doador = doadores[index];
        return DoadorCard(
          doador: doador,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => DoadorDetailScreen(doadorId: doador.id),
            ),
          ),
        );
      },
    );
  }
}

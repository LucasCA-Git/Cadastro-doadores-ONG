import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/eventos_provider.dart';
import '../../widgets/status_chip.dart';
import 'evento_detail_screen.dart';
import 'evento_form_screen.dart';

class EventosListScreen extends StatefulWidget {
  const EventosListScreen({super.key});

  @override
  State<EventosListScreen> createState() => _EventosListScreenState();
}

class _EventosListScreenState extends State<EventosListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<EventosProvider>().carregar(),
    );
  }

  Future<void> _abrir(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    if (mounted) context.read<EventosProvider>().carregar();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<EventosProvider>();
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    return Scaffold(
      appBar: AppBar(title: const Text('Eventos')),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _abrir(const EventoFormScreen()),
              icon: const Icon(Icons.add),
              label: const Text('Novo evento'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: p.carregar,
        child: p.erro != null
            ? EstadoLista(mensagem: p.erro!, erro: true, onTentarNovamente: p.carregar)
            : p.carregando && p.eventos.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : p.eventos.isEmpty
                    ? const EstadoLista(
                        mensagem: 'Nenhum evento ainda. Crie o primeiro, '
                            'por exemplo "Domingo da Misericórdia".')
                    : ListView.builder(
                        padding: const EdgeInsets.only(top: 8, bottom: 88),
                        itemCount: p.eventos.length,
                        itemBuilder: (context, i) {
                          final e = p.eventos[i];
                          return Card(
                            child: ListTile(
                              onTap: () => _abrir(EventoDetailScreen(eventoId: e.id)),
                              leading: const Icon(Icons.campaign_outlined),
                              title: Text(e.nome),
                              subtitle: Text(
                                '${formatarData(e.dataEvento)} · '
                                '${e.totalEnvios} convites · ${e.totalDoacoes} doações'
                                '${e.automacaoAtiva ? '\n⏰ ${e.descricaoAgenda}' : ''}',
                              ),
                              trailing: StatusChip(texto: e.status.label, cor: e.status.cor),
                            ),
                          );
                        },
                      ),
      ),
    );
  }
}

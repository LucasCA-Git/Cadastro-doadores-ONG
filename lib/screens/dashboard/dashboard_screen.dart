import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../models/dashboard.dart';
import '../../models/doacao.dart';
import '../../providers/dashboard_provider.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/status_chip.dart';
import '../doadores/doador_detail_screen.dart';

/// Painel do admin: quanto entrou, quando, de quem e quem parou de doar.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => context.read<DashboardProvider>().carregar(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<DashboardProvider>();
    final dados = p.dados;

    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard de doações')),
      body: RefreshIndicator(
        onRefresh: p.carregar,
        child: dados == null
            ? (p.erro != null
                ? EstadoLista(
                    mensagem: p.erro!, erro: true, onTentarNovamente: p.carregar)
                : const Center(child: CircularProgressIndicator()))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _Filtros(p: p),
                  if (p.carregando) const LinearProgressIndicator(),
                  if (p.erro != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(p.erro!,
                          style: const TextStyle(color: AppColors.danger)),
                    ),
                  const SizedBox(height: 12),
                  _Indicadores(d: dados),
                  const SizedBox(height: 20),
                  _Secao(
                    titulo: 'Arrecadação confirmada por ${p.agrupamento.label.toLowerCase()}',
                    child: _GraficoBarras(serie: dados.serie, agrupamento: p.agrupamento),
                  ),
                  _Secao(titulo: 'Por tipo de doação', child: _PorTipo(d: dados)),
                  _Secao(titulo: 'Situação das doações no período', child: _PorStatus(d: dados)),
                  _Secao(titulo: 'Maiores doadores (valor)', child: _TopDoadores(d: dados)),
                  _Secao(
                    titulo: 'Recorrentes sem doar há +${dados.diasAlerta} dias',
                    child: _SemDoar(d: dados),
                  ),
                ],
              ),
      ),
    );
  }
}

class _Filtros extends StatelessWidget {
  const _Filtros({required this.p});

  final DashboardProvider p;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        DropdownButton<PeriodoRapido>(
          value: p.periodo,
          items: PeriodoRapido.values
              .map((v) => DropdownMenuItem(value: v, child: Text(v.label)))
              .toList(),
          onChanged: (v) {
            if (v != null) p.mudarPeriodo(v);
          },
        ),
        for (final a in Agrupamento.values)
          ChoiceChip(
            label: Text(a.label),
            selected: p.agrupamento == a,
            onSelected: (_) => p.mudarAgrupamento(a),
          ),
      ],
    );
  }
}

class _Indicadores extends StatelessWidget {
  const _Indicadores({required this.d});

  final Dashboard d;

  @override
  Widget build(BuildContext context) {
    final cards = [
      StatCard(titulo: 'Arrecadado', valor: formatarMoeda(d.arrecadado), icone: Icons.payments_outlined),
      StatCard(titulo: 'Doações confirmadas', valor: '${d.quantidade}', icone: Icons.receipt_long),
      StatCard(titulo: 'Doadores que doaram', valor: '${d.doadoresUnicos}', icone: Icons.people_alt),
      StatCard(titulo: 'Ticket médio', valor: formatarMoeda(d.ticketMedio), icone: Icons.trending_up),
      StatCard(titulo: 'Novos cadastros', valor: '${d.novosCadastros}', icone: Icons.person_add_alt),
      StatCard(titulo: 'Primeira doação no período', valor: '${d.primeirasDoacoes}', icone: Icons.star_outline),
    ];
    return LayoutBuilder(builder: (context, c) {
      final colunas = c.maxWidth > 900 ? 3 : (c.maxWidth > 500 ? 2 : 1);
      final largura = (c.maxWidth - (colunas - 1) * 12) / colunas;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [for (final card in cards) SizedBox(width: largura, child: card)],
      );
    });
  }
}

class _Secao extends StatelessWidget {
  const _Secao({required this.titulo, required this.child});

  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titulo, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

/// Gráfico de barras simples (sem dependência externa).
class _GraficoBarras extends StatelessWidget {
  const _GraficoBarras({required this.serie, required this.agrupamento});

  final List<PontoSerie> serie;
  final Agrupamento agrupamento;

  String _rotulo(DateTime d) {
    switch (agrupamento) {
      case Agrupamento.semana:
        return DateFormat('dd/MM').format(d);
      case Agrupamento.mes:
        return DateFormat('MM/yy').format(d);
      case Agrupamento.ano:
        return DateFormat('yyyy').format(d);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (serie.isEmpty) {
      return const Text('Nenhuma doação confirmada no período.');
    }
    final maximo = serie.map((p) => p.valor).fold<double>(0, (a, b) => a > b ? a : b);
    const alturaMax = 150.0;

    return SizedBox(
      height: alturaMax + 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: serie.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final ponto = serie[i];
          final altura = maximo == 0 ? 2.0 : (ponto.valor / maximo) * alturaMax;
          return Tooltip(
            message: '${_rotulo(ponto.periodo)}: ${formatarMoeda(ponto.valor)} '
                '(${ponto.quantidade} doações)',
            child: SizedBox(
              width: 44,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    NumberFormat.compact(locale: 'pt_BR').format(ponto.valor),
                    style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    height: altura < 2 ? 2 : altura,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(_rotulo(ponto.periodo), style: const TextStyle(fontSize: 10)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _PorTipo extends StatelessWidget {
  const _PorTipo({required this.d});

  final Dashboard d;

  @override
  Widget build(BuildContext context) {
    if (d.porTipo.isEmpty) return const Text('Sem doações confirmadas.');
    final total = d.porTipo.values.fold<int>(0, (a, b) => a + b.$1);
    return Column(
      children: [
        for (final e in d.porTipo.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(e.key.label)),
                    Text('${e.value.$1} doações'
                        '${e.value.$2 > 0 ? ' · ${formatarMoeda(e.value.$2)}' : ''}'),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: total == 0 ? 0 : e.value.$1 / total,
                  minHeight: 6,
                  color: AppColors.secondary,
                  backgroundColor: AppColors.secondary.withOpacity(0.15),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PorStatus extends StatelessWidget {
  const _PorStatus({required this.d});

  final Dashboard d;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final s in StatusDoacao.values)
          StatusChip(
            texto: '${s.label}: ${d.porStatus[s]?.$1 ?? 0}'
                '${(d.porStatus[s]?.$2 ?? 0) > 0 ? ' (${formatarMoeda(d.porStatus[s]!.$2)})' : ''}',
            cor: s.cor,
          ),
      ],
    );
  }
}

class _TopDoadores extends StatelessWidget {
  const _TopDoadores({required this.d});

  final Dashboard d;

  @override
  Widget build(BuildContext context) {
    if (d.topDoadores.isEmpty) return const Text('Sem doações financeiras no período.');
    return Column(
      children: [
        for (final (i, t) in d.topDoadores.indexed)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(
              backgroundColor: AppColors.secondary.withOpacity(0.2),
              child: Text('${i + 1}'),
            ),
            title: Text(t.nome),
            subtitle: Text('${t.quantidade} doações'),
            trailing: Text(formatarMoeda(t.valor),
                style: const TextStyle(fontWeight: FontWeight.bold)),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => DoadorDetailScreen(doadorId: t.doadorId),
            )),
          ),
      ],
    );
  }
}

class _SemDoar extends StatelessWidget {
  const _SemDoar({required this.d});

  final Dashboard d;

  @override
  Widget build(BuildContext context) {
    if (d.doadoresSemDoar.isEmpty) {
      return const Text('Todos os doadores recorrentes estão em dia. 🙌');
    }
    return Column(
      children: [
        for (final s in d.doadoresSemDoar)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.warning_amber, color: Colors.orange),
            title: Text(s.nome),
            subtitle: Text(
              '${s.frequencia.label} · ${formatarTelefone(s.telefone)}\n'
              'Última doação: ${s.ultima == null ? 'nenhuma' : formatarData(s.ultima)}',
            ),
            isThreeLine: true,
            onTap: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => DoadorDetailScreen(doadorId: s.id),
            )),
          ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../providers/doadores_provider.dart';
import '../widgets/stat_card.dart';
import 'doadores/doador_form_screen.dart';
import 'doadores/doadores_list_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DoadoresProvider>();
    final viewport = MediaQuery.sizeOf(context).width;
    final margem = ((viewport - 1040) / 2).clamp(20.0, double.infinity);

    return Scaffold(
      appBar: AppBar(title: const Text('Santo Angelus')),
      body: RefreshIndicator(
        onRefresh: provider.carregar,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding:
              EdgeInsets.symmetric(horizontal: margem.toDouble(), vertical: 28),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(18),
                gradient: const LinearGradient(
                  colors: [AppColors.primaryDark, AppColors.primary],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Missão Católica Santo Angelus',
                    style: TextStyle(color: Color(0xFFFFD79A), fontSize: 15),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Cadastro de doadores',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFFD79A),
                          foregroundColor: AppColors.primaryDark,
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DoadoresListScreen(),
                          ),
                        ),
                        icon: const Icon(Icons.people_outline),
                        label: const Text('Ver doadores'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          disabledForegroundColor: Colors.white54,
                          side: const BorderSide(color: Colors.white70),
                        ),
                        onPressed: provider.carregando ||
                                provider.erroAoCarregar
                            ? null
                            : () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const DoadorFormScreen(),
                                  ),
                                ),
                        icon: const Icon(Icons.add),
                        label: const Text('Novo doador'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Text('Visão geral', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            if (provider.erroAoCarregar)
              OutlinedButton.icon(
                onPressed: provider.carregar,
                icon: const Icon(Icons.refresh),
                label: const Text('Falha ao carregar. Tentar novamente'),
              )
            else if (provider.carregando)
              const LinearProgressIndicator()
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  const espaco = 12.0;
                  final largura = constraints.maxWidth;
                  final colunas = largura >= 720
                      ? 3
                      : largura >= 480
                          ? 2
                          : 1;
                  final larguraCard =
                      (largura - espaco * (colunas - 1)) / colunas;
                  return Wrap(
                    spacing: espaco,
                    runSpacing: espaco,
                    children: [
                      for (final (titulo, valor, icone) in [
                        (
                          'Doadores cadastrados',
                          provider.totalDoadores,
                          Icons.people_outline
                        ),
                        (
                          'Doadores ativos',
                          provider.totalAtivos,
                          Icons.check_circle_outline
                        ),
                        (
                          'Doadores ativos mensais',
                          provider.totalDoacoesMensais,
                          Icons.calendar_month
                        ),
                      ])
                        SizedBox(
                          width: larguraCard,
                          child: StatCard(
                              titulo: titulo, valor: '$valor', icone: icone),
                        ),
                    ],
                  );
                },
              ),
            const SizedBox(height: 24),
            const Text(
              'Os cadastros ficam salvos neste navegador ou dispositivo. '
              'A lista inicial contém registros de exemplo.',
            ),
          ],
        ),
      ),
    );
  }
}

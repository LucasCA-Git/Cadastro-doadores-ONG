import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../data/api_repositories.dart';
import '../providers/auth_provider.dart';
import '../providers/doadores_provider.dart';
import '../widgets/stat_card.dart';
import 'cadastro/qr_cadastro_screen.dart';
import 'dashboard/dashboard_screen.dart';
import 'doacoes/doacoes_list_screen.dart';
import 'doadores/doadores_list_screen.dart';
import 'eventos/eventos_list_screen.dart';
import 'lembretes/lembretes_screen.dart';

/// Painel inicial do app: visão geral rápida + acesso aos módulos.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _lembretesPendentes = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _atualizar());
  }

  Future<void> _atualizar() async {
    final doadores = context.read<DoadoresProvider>().carregar();
    try {
      final n = await context.read<LembreteRepository>().pendentes();
      if (mounted) setState(() => _lembretesPendentes = n);
    } catch (_) {
      // O contador é só um atalho; erros aparecem na própria tela de lembretes.
    }
    await doadores;
  }

  Future<void> _abrir(Widget tela) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));
    if (mounted) _atualizar();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DoadoresProvider>();
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Santo Angelus'),
        actions: [
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthProvider>().sair(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _atualizar,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Saudacao(nome: auth.nome),
            const SizedBox(height: 14),
            _CabecalhoInstitucional(),
            if (provider.erro != null) ...[
              const SizedBox(height: 12),
              Text(provider.erro!,
                  style: const TextStyle(color: AppColors.danger)),
            ],
            const SizedBox(height: 20),
            Text(
              'Visão geral',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    titulo: 'Doadores cadastrados',
                    valor: '${provider.totalDoadores}',
                    icone: Icons.volunteer_activism,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    titulo: 'Doadores ativos',
                    valor: '${provider.totalAtivos}',
                    icone: Icons.check_circle_outline,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            StatCard(
              titulo: 'Doadores recorrentes mensais',
              valor: '${provider.totalDoacoesMensais}',
              icone: Icons.calendar_month,
            ),
            const SizedBox(height: 24),
            Text(
              'Módulos',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 10),
            _ModuloTile(
              icone: Icons.dashboard_outlined,
              titulo: 'Dashboard',
              subtitulo: 'Arrecadação por semana, mês e ano; maiores doadores',
              habilitado: true,
              onTap: () => _abrir(const DashboardScreen()),
            ),
            const SizedBox(height: 10),
            _ModuloTile(
              icone: Icons.receipt_long,
              titulo: 'Doações',
              subtitulo: 'Registrar, confirmar e cancelar doações',
              habilitado: true,
              onTap: () => _abrir(const DoacoesListScreen()),
            ),
            const SizedBox(height: 10),
            _ModuloTile(
              icone: Icons.qr_code_2,
              titulo: 'QR code de cadastro',
              subtitulo: 'Formulário com PIX para novos doadores se cadastrarem',
              habilitado: true,
              onTap: () => _abrir(const QrCadastroScreen()),
            ),
            const SizedBox(height: 10),
            _ModuloTile(
              icone: Icons.people_alt,
              titulo: 'Doadores',
              subtitulo: 'Cadastrar, consultar e gerenciar doadores',
              habilitado: true,
              onTap: () => _abrir(const DoadoresListScreen()),
            ),
            const SizedBox(height: 10),
            _ModuloTile(
              icone: Icons.notifications_active_outlined,
              titulo: 'Lembretes de doação',
              subtitulo: _lembretesPendentes > 0
                  ? '$_lembretesPendentes aguardando sua aprovação'
                  : 'Mensagens automáticas por frequência (semanal, mensal...)',
              habilitado: true,
              destaque: _lembretesPendentes > 0,
              onTap: () => _abrir(const LembretesScreen()),
            ),
            const SizedBox(height: 10),
            _ModuloTile(
              icone: Icons.campaign_outlined,
              titulo: 'Eventos',
              subtitulo: 'Domingo da Misericórdia e outras campanhas no WhatsApp',
              habilitado: true,
              onTap: () => _abrir(const EventosListScreen()),
            ),
            const SizedBox(height: 10),
            _ModuloTile(
              icone: Icons.diversity_3,
              titulo: 'Beneficiários',
              subtitulo:
                  'Colo de Mãe, Missão de Rua, Caminhando na Fé, Taekwondo',
              habilitado: false,
              onTap: () => _emBreve(context),
            ),
          ],
        ),
      ),
    );
  }

  void _emBreve(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Módulo previsto para uma próxima fase do projeto.'),
      ),
    );
  }
}

class _CabecalhoInstitucional extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.25),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.secondary, width: 1.5),
            ),
            child: const Icon(Icons.church, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Missão Católica Santo Angelus',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  '"Ser o sustento para o corpo e para a alma"',
                  style: TextStyle(
                    color: Colors.white70,
                    fontStyle: FontStyle.italic,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ModuloTile extends StatelessWidget {
  const _ModuloTile({
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.habilitado,
    required this.onTap,
    this.destaque = false,
  });

  final IconData icone;
  final String titulo;
  final String subtitulo;
  final bool habilitado;
  final VoidCallback onTap;

  /// Mostra um selo laranja (ex.: há lembretes para aprovar).
  final bool destaque;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: (habilitado ? AppColors.primary : AppColors.textMuted)
                .withOpacity(0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icone,
            color: habilitado ? AppColors.primary : AppColors.textMuted,
          ),
        ),
        title: Text(
          titulo,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitulo,
          style: destaque
              ? const TextStyle(color: Colors.orange, fontWeight: FontWeight.w600)
              : null,
        ),
        trailing: habilitado
            ? const Icon(Icons.chevron_right)
            : Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Em breve',
                  style: TextStyle(fontSize: 11),
                ),
              ),
      ),
    );
  }
}

/// "Olá" com o nome do voluntário logado.
class _Saudacao extends StatelessWidget {
  const _Saudacao({this.nome});

  final String? nome;

  @override
  Widget build(BuildContext context) {
    final primeiroNome =
        (nome?.trim().isNotEmpty ?? false) ? nome!.trim().split(' ').first : 'voluntário(a)';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Olá, $primeiroNome!',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 2),
        Text(
          'Obrigado por apoiar a missão hoje.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

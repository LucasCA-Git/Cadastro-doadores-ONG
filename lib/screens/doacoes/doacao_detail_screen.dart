import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../data/api_repositories.dart';
import '../../models/doacao.dart';
import '../../providers/auth_provider.dart';
import '../../providers/doacoes_provider.dart';
import '../../widgets/status_chip.dart';

/// Detalhe da doação com as ações de controle e o histórico de auditoria.
class DoacaoDetailScreen extends StatefulWidget {
  const DoacaoDetailScreen({super.key, required this.doacaoId});

  final String doacaoId;

  @override
  State<DoacaoDetailScreen> createState() => _DoacaoDetailScreenState();
}

class _DoacaoDetailScreenState extends State<DoacaoDetailScreen> {
  late final DoacaoRepository _repo = context.read<DoacoesProvider>().repo;
  Doacao? _doacao;
  List<RegistroAuditoria> _historico = [];
  String? _erro;
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final d = await _repo.obter(widget.doacaoId);
      final h = await _repo.historico(widget.doacaoId);
      if (mounted) setState(() {
        _doacao = d;
        _historico = h;
        _erro = null;
      });
    } catch (e) {
      if (mounted) setState(() => _erro = e.toString());
    }
  }

  Future<void> _executar(Future<void> Function() acao, String sucesso) async {
    setState(() => _ocupado = true);
    try {
      await acao();
      await _carregar();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(sucesso)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
    if (mounted) setState(() => _ocupado = false);
  }

  Future<void> _confirmar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirmar recebimento'),
        content: Text('Confirma que a doação de ${_doacao!.descricaoCurta} foi recebida?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Voltar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirmar')),
        ],
      ),
    );
    if (ok == true) {
      await _executar(() => _repo.confirmar(widget.doacaoId), 'Doação confirmada.');
    }
  }

  Future<void> _cancelar() async {
    final motivo = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar doação'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('A doação não é apagada: fica registrada como cancelada, com o motivo.'),
            const SizedBox(height: 12),
            TextField(
              controller: motivo,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Motivo *'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Voltar')),
          ElevatedButton(
            onPressed: () {
              if (motivo.text.trim().length >= 3) Navigator.pop(ctx, true);
            },
            child: const Text('Cancelar doação'),
          ),
        ],
      ),
    );
    final texto = motivo.text.trim();
    motivo.dispose();
    if (ok == true) {
      await _executar(() => _repo.cancelar(widget.doacaoId, texto), 'Doação cancelada.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _doacao;
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    return Scaffold(
      appBar: AppBar(title: const Text('Doação')),
      body: d == null
          ? Center(
              child: _erro != null
                  ? Text(_erro!, style: const TextStyle(color: AppColors.danger))
                  : const CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(d.descricaoCurta,
                          style: Theme.of(context).textTheme.headlineSmall),
                    ),
                    StatusChip(texto: d.status.label, cor: d.status.cor),
                  ],
                ),
                const SizedBox(height: 16),
                _Linha('Doador', d.doador.nome),
                _Linha('Data da doação', formatarData(d.dataDoacao)),
                _Linha('Tipo', d.tipo.label),
                if (d.valor != null) _Linha('Valor', formatarMoeda(d.valor)),
                if (d.descricaoItens != null) _Linha('Itens / serviço', d.descricaoItens!),
                if (d.formaPagamento != null) _Linha('Forma de pagamento', d.formaPagamento!.label),
                if (d.evento != null) _Linha('Evento', d.evento!.nome),
                if (d.observacoes != null) _Linha('Observações', d.observacoes!),
                _Linha('Registrada por', '${d.criadoPor?.nome ?? '—'} em ${formatarDataHora(d.criadoEm)}'),
                if (d.confirmadoPor != null)
                  _Linha('Confirmada por', '${d.confirmadoPor!.nome} em ${formatarDataHora(d.confirmadoEm)}'),
                if (d.motivoCancelamento != null) _Linha('Motivo do cancelamento', d.motivoCancelamento!),
                const SizedBox(height: 16),
                if (_ocupado) const LinearProgressIndicator(),
                if (d.status == StatusDoacao.pendente)
                  ElevatedButton.icon(
                    onPressed: _ocupado ? null : _confirmar,
                    icon: const Icon(Icons.check),
                    label: const Text('Confirmar recebimento'),
                  ),
                if (d.status == StatusDoacao.pendente ||
                    (d.status == StatusDoacao.confirmada && isAdmin))
                  TextButton.icon(
                    onPressed: _ocupado ? null : _cancelar,
                    icon: const Icon(Icons.block, color: AppColors.danger),
                    label: const Text('Cancelar doação',
                        style: TextStyle(color: AppColors.danger)),
                  ),
                const SizedBox(height: 20),
                Text('Histórico', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                for (final h in _historico)
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.history, size: 20),
                    title: Text(h.acaoLabel),
                    subtitle: Text('${h.usuario ?? 'Sistema'} · ${formatarDataHora(h.quando)}'),
                  ),
              ],
            ),
    );
  }
}

class _Linha extends StatelessWidget {
  const _Linha(this.titulo, this.valor);

  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.bodySmall),
          Text(valor, style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }
}

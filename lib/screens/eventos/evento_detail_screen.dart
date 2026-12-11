import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../data/api_repositories.dart';
import '../../models/evento.dart';
import '../../providers/auth_provider.dart';
import '../../providers/eventos_provider.dart';
import '../../widgets/status_chip.dart';
import '../doacoes/doacao_form_screen.dart';
import 'evento_form_screen.dart';

/// Painel do evento: prévia do público, botão Disparar e acompanhamento.
class EventoDetailScreen extends StatefulWidget {
  const EventoDetailScreen({super.key, required this.eventoId});

  final String eventoId;

  @override
  State<EventoDetailScreen> createState() => _EventoDetailScreenState();
}

class _EventoDetailScreenState extends State<EventoDetailScreen> {
  late final EventoRepository _repo = context.read<EventosProvider>().repo;
  ResumoEvento? _resumo;
  PublicoEvento? _publico;
  List<EnvioMensagem> _envios = [];
  String? _erro;
  bool _disparando = false;
  Timer? _atualizacao;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  @override
  void dispose() {
    _atualizacao?.cancel();
    super.dispose();
  }

  Future<void> _carregar() async {
    try {
      final resultados = await Future.wait([
        _repo.resumo(widget.eventoId),
        _repo.publico(widget.eventoId),
        _repo.envios(widget.eventoId),
      ]);
      if (!mounted) return;
      setState(() {
        _resumo = resultados[0] as ResumoEvento;
        _publico = resultados[1] as PublicoEvento;
        _envios = resultados[2] as List<EnvioMensagem>;
        _erro = null;
      });
      _agendarAtualizacao();
    } catch (e) {
      if (mounted) setState(() => _erro = e.toString());
    }
  }

  /// Enquanto estiver enviando, atualiza o painel a cada 3 segundos.
  void _agendarAtualizacao() {
    _atualizacao?.cancel();
    if (_resumo?.evento.status == StatusEvento.enviando) {
      _atualizacao = Timer(const Duration(seconds: 3), _carregar);
    }
  }

  Future<void> _disparar() async {
    final pub = _publico!;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Disparar convites?'),
        content: Text(
          '${pub.novos} doador(es) vão receber a mensagem no WhatsApp.'
          '${pub.jaEnviados > 0 ? '\nQuem já recebeu ${pub.ocorrencia == 'unica' ? 'este evento' : 'o envio de hoje'} não recebe de novo.' : ''}'
          '${pub.modoSimulacao ? '\n\nMODO SIMULAÇÃO: nada será enviado de verdade (WhatsApp não configurado na API).' : ''}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Voltar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Disparar')),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _disparando = true);
    try {
      final (enfileirados, _, simulacao) = await _repo.disparar(widget.eventoId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
            '$enfileirados convite(s) na fila${simulacao ? ' (simulação)' : ''}.',
          ),
        ));
      }
      await _carregar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
    if (mounted) setState(() => _disparando = false);
  }

  Future<void> _cancelarEvento() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancelar evento?'),
        content: const Text('Envios ainda na fila serão interrompidos.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Voltar')),
          ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Cancelar evento')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _repo.cancelar(widget.eventoId);
      await _carregar();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = _resumo;
    final pub = _publico;
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    if (r == null || pub == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Evento')),
        body: Center(
          child: _erro != null
              ? Text(_erro!, style: const TextStyle(color: AppColors.danger))
              : const CircularProgressIndicator(),
        ),
      );
    }
    final e = r.evento;
    final podeDisparar = isAdmin && e.status != StatusEvento.cancelado && pub.novos > 0;

    return Scaffold(
      appBar: AppBar(
        title: Text(e.nome),
        actions: [
          if (isAdmin && e.status != StatusEvento.cancelado)
            PopupMenuButton<String>(
              onSelected: (v) async {
                if (v == 'editar') {
                  await Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => EventoFormScreen(evento: e),
                  ));
                  _carregar();
                } else if (v == 'cancelar') {
                  _cancelarEvento();
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'editar', child: Text('Editar')),
                PopupMenuItem(value: 'cancelar', child: Text('Cancelar evento')),
              ],
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'doacao-evento',
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => DoacaoFormScreen(eventoInicial: e)))
            .then((_) => _carregar()),
        icon: const Icon(Icons.add),
        label: const Text('Doação do evento'),
      ),
      body: RefreshIndicator(
        onRefresh: _carregar,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${formatarData(e.dataEvento)}'
                      '${e.disparadoEm != null ? ' · disparado em ${formatarDataHora(e.disparadoEm)}' : ''}'),
                ),
                StatusChip(texto: e.status.label, cor: e.status.cor),
              ],
            ),
            if (e.descricao?.isNotEmpty ?? false) ...[
              const SizedBox(height: 8),
              Text(e.descricao!),
            ],
            const SizedBox(height: 16),
            _Card(
              titulo: 'Agendamento',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    Icon(
                      e.automacaoAtiva ? Icons.schedule_send : Icons.touch_app_outlined,
                      color: e.automacaoAtiva ? AppColors.success : AppColors.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(e.descricaoAgenda)),
                  ]),
                  const SizedBox(height: 6),
                  Text(
                    e.automacaoAtiva && e.proximoEnvio != null
                        ? 'Próximo envio automático: ${formatarDataHora(e.proximoEnvio)}'
                        : e.recorrencia == RecorrenciaEvento.nenhuma
                            ? 'Sem envio automático: use o botão Disparar.'
                            : 'Envio automático desligado (edite o evento para ativar).',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (r.ocorrencias.length > 1 ||
                      (r.ocorrencias.isNotEmpty && r.ocorrencias.first.$1 != 'unica')) ...[
                    const SizedBox(height: 10),
                    Text('Envios anteriores', style: Theme.of(context).textTheme.labelLarge),
                    for (final (data, qtd) in r.ocorrencias)
                      Text('${data == 'unica' ? 'Disparo único' : formatarData(DateTime.parse(data))}: $qtd mensagem(ns)'),
                  ],
                ],
              ),
            ),
            _Card(
              titulo: 'Arrecadação do evento',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${formatarMoeda(r.arrecadado)}'
                    '${r.meta != null ? ' de ${formatarMoeda(r.meta)}' : ''}',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text('${r.quantidadeDoacoes} doações confirmadas'),
                  if (r.percentualMeta != null) ...[
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: r.percentualMeta! / 100,
                      minHeight: 8,
                      color: AppColors.success,
                      backgroundColor: AppColors.success.withOpacity(0.15),
                    ),
                  ],
                ],
              ),
            ),
            _Card(
              titulo: 'Convites pelo WhatsApp',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in EnvioMensagem.rotulos.entries)
                        StatusChip(
                          texto: '${s.value}: ${r.envios[s.key] ?? 0}',
                          cor: s.key == 'FALHOU'
                              ? AppColors.danger
                              : s.key == 'PENDENTE'
                                  ? Colors.orange
                                  : AppColors.success,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Público: ${pub.total} com autorização · ${pub.novos} ainda não receberam'
                    '${pub.semConsentimento > 0 ? ' · ${pub.semConsentimento} sem autorização (não recebem)' : ''}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (pub.modoSimulacao)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Modo simulação: configure a WhatsApp Cloud API na API para enviar de verdade.',
                        style: TextStyle(color: Colors.orange, fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (isAdmin)
                    ElevatedButton.icon(
                      onPressed: podeDisparar && !_disparando ? _disparar : null,
                      icon: const Icon(Icons.send),
                      label: Text(_disparando
                          ? 'Disparando...'
                          : pub.novos > 0
                              ? 'Disparar para ${pub.novos} doador(es)'
                              : 'Todos já receberam'),
                    ),
                ],
              ),
            ),
            _Card(
              titulo: 'Prévia da mensagem',
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCF8C6),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (pub.imagemUrl != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          _repo.urlImagem(pub.imagemUrl!),
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Text('[imagem]'),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(pub.previaMensagem),
                  ],
                ),
              ),
            ),
            if (_envios.isNotEmpty)
              _Card(
                titulo: 'Envios',
                child: Column(
                  children: [
                    for (final env in _envios)
                      ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(env.nomeDoador),
                        subtitle: Text(env.erro ?? formatarTelefone(env.telefone),
                            style: TextStyle(
                                color: env.erro != null ? AppColors.danger : null)),
                        trailing: Text(env.ocorrencia == 'unica'
                            ? env.statusLabel
                            : '${env.statusLabel}\n${formatarData(DateTime.parse(env.ocorrencia))}',
                            textAlign: TextAlign.end),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.titulo, required this.child});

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
            const SizedBox(height: 10),
            child,
          ],
        ),
      ),
    );
  }
}

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/theme/app_colors.dart';
import '../../models/doador.dart';
import '../../models/evento.dart';
import '../../providers/eventos_provider.dart';

/// Criação/edição de evento (ex.: Domingo da Misericórdia).
class EventoFormScreen extends StatefulWidget {
  const EventoFormScreen({super.key, this.evento});

  final Evento? evento;

  @override
  State<EventoFormScreen> createState() => _EventoFormScreenState();
}

class _EventoFormScreenState extends State<EventoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nome = TextEditingController(text: widget.evento?.nome);
  late final _descricao = TextEditingController(text: widget.evento?.descricao);
  late final _mensagem = TextEditingController(
    text: widget.evento?.mensagem ??
        'Olá, {{nome}}! No {{evento}} a Missão Santo Angelus conta com você. '
            'Sua doação vira sustento para o corpo e para a alma.',
  );
  late final _template = TextEditingController(text: widget.evento?.whatsappTemplate);
  late final _oracao = TextEditingController(text: widget.evento?.oracao);
  late final _meta = TextEditingController(
    text: widget.evento?.metaValor?.toStringAsFixed(2),
  );

  late DateTime _data = widget.evento?.dataEvento ??
      DateTime.now().add(const Duration(days: 7));
  late bool _apenasAtivos = widget.evento?.filtroApenasAtivos ?? true;
  late TipoDoacao? _filtroTipo = widget.evento?.filtroTipoDoacao;
  late FrequenciaDoacao? _filtroFrequencia = widget.evento?.filtroFrequencia;
  bool _salvando = false;

  // Imagem e agendamento automático
  late String? _imagemUrl = widget.evento?.imagemUrl;
  bool _enviandoImagem = false;
  late RecorrenciaEvento _recorrencia =
      widget.evento?.recorrencia ?? RecorrenciaEvento.nenhuma;
  late int? _diaSemana = widget.evento?.diaSemana ?? 0;
  late TimeOfDay _hora = _lerHora(widget.evento?.horaEnvio ?? '09:00');
  late final List<DateTime> _datasEnvio = [...?widget.evento?.datasEnvio];
  late bool _automacao = widget.evento?.automacaoAtiva ?? false;

  static TimeOfDay _lerHora(String hhmm) {
    final p = hhmm.split(':');
    return TimeOfDay(hour: int.parse(p[0]), minute: int.parse(p[1]));
  }

  String get _horaTexto =>
      '${_hora.hour.toString().padLeft(2, '0')}:${_hora.minute.toString().padLeft(2, '0')}';

  Future<void> _escolherImagem() async {
    final r = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    final arquivo = r?.files.single;
    if (arquivo?.bytes == null || !mounted) return;
    if (arquivo!.size > 5 * 1024 * 1024) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('A imagem deve ter no máximo 5 MB.')));
      return;
    }
    setState(() => _enviandoImagem = true);
    try {
      final url = await context
          .read<EventosProvider>()
          .repo
          .enviarImagem(arquivo.bytes!, arquivo.name);
      if (mounted) setState(() => _imagemUrl = url);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    }
    if (mounted) setState(() => _enviandoImagem = false);
  }

  Future<void> _escolherHora() async {
    final h = await showTimePicker(context: context, initialTime: _hora);
    if (h != null) setState(() => _hora = h);
  }

  Future<void> _adicionarDataEnvio() async {
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 730)),
      helpText: _recorrencia == RecorrenciaEvento.anual
          ? 'Dia que se repete todo ano'
          : 'Data de envio',
    );
    if (d == null) return;
    setState(() {
      _datasEnvio.add(d);
      _datasEnvio.sort();
    });
  }

  @override
  void dispose() {
    for (final c in [_nome, _descricao, _mensagem, _template, _meta, _oracao]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _escolherData() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _data,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (d != null) setState(() => _data = d);
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_automacao &&
        (_recorrencia == RecorrenciaEvento.anual ||
            _recorrencia == RecorrenciaEvento.datas) &&
        _datasEnvio.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Adicione ao menos uma data de envio.')));
      return;
    }
    setState(() => _salvando = true);
    try {
      final evento = await context.read<EventosProvider>().repo.salvar(
            id: widget.evento?.id,
            nome: _nome.text.trim(),
            descricao: _descricao.text.trim(),
            dataEvento: DateTime(_data.year, _data.month, _data.day, 12),
            mensagem: _mensagem.text.trim(),
            oracao: _oracao.text.trim(),
            imagemUrl: _imagemUrl,
            recorrencia: _recorrencia,
            diaSemana: _recorrencia == RecorrenciaEvento.semanal ? _diaSemana : null,
            horaEnvio: _horaTexto,
            datasEnvio: _datasEnvio,
            automacaoAtiva:
                _automacao && _recorrencia != RecorrenciaEvento.nenhuma,
            whatsappTemplate: _template.text.trim(),
            metaValor: lerValorDigitado(_meta.text),
            filtroApenasAtivos: _apenasAtivos,
            filtroTipoDoacao: _filtroTipo,
            filtroFrequencia: _filtroFrequencia,
          );
      if (mounted) Navigator.of(context).pop(evento);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.evento == null ? 'Novo evento' : 'Editar evento')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nome,
              decoration: const InputDecoration(
                labelText: 'Nome do evento *',
                hintText: 'Domingo da Misericórdia',
              ),
              validator: (v) => (v == null || v.trim().length < 3) ? 'Informe o nome' : null,
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: _escolherData,
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Data do evento *'),
                child: Row(children: [
                  Expanded(child: Text(formatarData(_data))),
                  const Icon(Icons.calendar_today, size: 18),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _descricao,
              decoration: const InputDecoration(labelText: 'Descrição interna'),
              maxLines: 2,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _meta,
              decoration: const InputDecoration(labelText: r'Meta de arrecadação (R$)'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            const SizedBox(height: 20),
            Text('Mensagem no WhatsApp', style: Theme.of(context).textTheme.titleMedium),
            const Text(
              'Ordem do envio: imagem, oração e depois o pedido.',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            _SeletorImagem(
              imagemUrl: _imagemUrl,
              urlCompleta: _imagemUrl == null
                  ? null
                  : context.read<EventosProvider>().repo.urlImagem(_imagemUrl!),
              enviando: _enviandoImagem,
              onEscolher: _escolherImagem,
              onRemover: () => setState(() => _imagemUrl = null),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _oracao,
              decoration: const InputDecoration(
                labelText: 'Oração (opcional)',
                hintText: 'Senhor, abençoa cada mão que se estende...',
                helperText: 'Enviada antes do pedido. Sem quebras de linha no WhatsApp.',
              ),
              maxLines: 3,
              maxLength: 900,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _mensagem,
              decoration: const InputDecoration(
                labelText: 'Texto do convite *',
                helperText: 'Use {{nome}} e {{evento}}. Deve ser igual ao template aprovado na Meta.',
                helperMaxLines: 2,
              ),
              maxLines: 4,
              validator: (v) => (v == null || v.trim().length < 10) ? 'Escreva a mensagem' : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _template,
              decoration: const InputDecoration(
                labelText: 'Nome do template na Meta',
                hintText: 'convite_evento_doacao',
                helperText: 'Obrigatório para envio real. Corpo: {{1}} = nome, {{2}} = evento, {{3}} = oração. Cabeçalho: imagem.',
                helperMaxLines: 2,
              ),
              validator: (v) => (v != null && v.isNotEmpty && !RegExp(r'^[a-z0-9_]+$').hasMatch(v))
                  ? 'Só letras minúsculas, números e _'
                  : null,
            ),
            const SizedBox(height: 20),
            Text('Quem recebe', style: Theme.of(context).textTheme.titleMedium),
            const Text(
              'Só doadores que autorizaram contato pelo WhatsApp.',
              style: TextStyle(color: AppColors.textMuted),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Apenas doadores ativos'),
              value: _apenasAtivos,
              onChanged: (v) => setState(() => _apenasAtivos = v),
            ),
            DropdownButtonFormField<TipoDoacao?>(
              value: _filtroTipo,
              decoration: const InputDecoration(labelText: 'Tipo de doador'),
              items: [
                const DropdownMenuItem<TipoDoacao?>(value: null, child: Text('Todos')),
                ...TipoDoacao.values.map(
                    (t) => DropdownMenuItem<TipoDoacao?>(value: t, child: Text(t.label))),
              ],
              onChanged: (v) => setState(() => _filtroTipo = v),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<FrequenciaDoacao?>(
              value: _filtroFrequencia,
              decoration: const InputDecoration(labelText: 'Frequência'),
              items: [
                const DropdownMenuItem<FrequenciaDoacao?>(value: null, child: Text('Todas')),
                ...FrequenciaDoacao.values.map((f) =>
                    DropdownMenuItem<FrequenciaDoacao?>(value: f, child: Text(f.label))),
              ],
              onChanged: (v) => setState(() => _filtroFrequencia = v),
            ),
            const SizedBox(height: 20),
            Text('Envio automático', style: Theme.of(context).textTheme.titleMedium),
            const Text(
              'O evento fica salvo e é disparado sozinho nas datas escolhidas (horário de Brasília).',
              style: TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<RecorrenciaEvento>(
              value: _recorrencia,
              decoration: const InputDecoration(labelText: 'Repetição'),
              items: RecorrenciaEvento.values
                  .map((r) => DropdownMenuItem(value: r, child: Text(r.label)))
                  .toList(),
              onChanged: (v) => setState(() {
                _recorrencia = v!;
                if (v == RecorrenciaEvento.nenhuma) _automacao = false;
              }),
            ),
            if (_recorrencia == RecorrenciaEvento.semanal) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                value: _diaSemana,
                decoration: const InputDecoration(labelText: 'Dia da semana'),
                items: [
                  for (var i = 0; i < 7; i++)
                    DropdownMenuItem(value: i, child: Text(diasDaSemana[i])),
                ],
                onChanged: (v) => setState(() => _diaSemana = v),
              ),
            ],
            if (_recorrencia == RecorrenciaEvento.anual ||
                _recorrencia == RecorrenciaEvento.datas) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final d in _datasEnvio)
                    InputChip(
                      label: Text(_recorrencia == RecorrenciaEvento.anual
                          ? '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')} (todo ano)'
                          : formatarData(d)),
                      onDeleted: () => setState(() => _datasEnvio.remove(d)),
                    ),
                  ActionChip(
                    avatar: const Icon(Icons.add, size: 18),
                    label: const Text('Adicionar data'),
                    onPressed: _adicionarDataEnvio,
                  ),
                ],
              ),
            ],
            if (_recorrencia != RecorrenciaEvento.nenhuma) ...[
              const SizedBox(height: 14),
              InkWell(
                onTap: _escolherHora,
                child: InputDecorator(
                  decoration: const InputDecoration(labelText: 'Horário do envio'),
                  child: Row(children: [
                    Expanded(child: Text(_horaTexto)),
                    const Icon(Icons.schedule, size: 18),
                  ]),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Ativar envio automático'),
                subtitle: const Text(
                    'Desligado, o evento fica salvo e você dispara manualmente.'),
                value: _automacao,
                onChanged: (v) => setState(() => _automacao = v),
              ),
            ],
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _salvando ? null : _salvar,
              icon: const Icon(Icons.save),
              label: Text(_salvando ? 'Salvando...' : 'Salvar evento'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Prévia e escolha da imagem do cabeçalho (ex.: pessoas beneficiadas).
class _SeletorImagem extends StatelessWidget {
  const _SeletorImagem({
    required this.imagemUrl,
    required this.urlCompleta,
    required this.enviando,
    required this.onEscolher,
    required this.onRemover,
  });

  final String? imagemUrl;
  final String? urlCompleta;
  final bool enviando;
  final VoidCallback onEscolher;
  final VoidCallback onRemover;

  @override
  Widget build(BuildContext context) {
    if (enviando) return const LinearProgressIndicator();
    if (urlCompleta == null) {
      return OutlinedButton.icon(
        onPressed: onEscolher,
        icon: const Icon(Icons.image_outlined),
        label: const Text('Adicionar imagem (JPG/PNG, até 5 MB)'),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(
            urlCompleta!,
            height: 180,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 80,
              alignment: Alignment.center,
              color: Colors.grey.shade200,
              child: const Text('Não foi possível mostrar a imagem'),
            ),
          ),
        ),
        Row(children: [
          TextButton.icon(
            onPressed: onEscolher,
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Trocar'),
          ),
          TextButton.icon(
            onPressed: onRemover,
            icon: const Icon(Icons.delete_outline),
            label: const Text('Remover'),
          ),
        ]),
      ],
    );
  }
}

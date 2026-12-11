import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/api/api_client.dart';
import '../../core/theme/app_colors.dart';

/// QR code que leva ao formulário público de cadastro.
///
/// A pessoa nova não tem o app: escaneia o QR (impresso na igreja, num
/// evento, no folheto), preenche os dados, vê o PIX da missão e, ao enviar,
/// já vira doador no sistema.
class QrCadastroScreen extends StatefulWidget {
  const QrCadastroScreen({super.key});

  @override
  State<QrCadastroScreen> createState() => _QrCadastroScreenState();
}

class _QrCadastroScreenState extends State<QrCadastroScreen> {
  late final ApiClient _api = context.read<ApiClient>();
  late Future<Map<String, dynamic>> _config = _carregar();

  Future<Map<String, dynamic>> _carregar() async =>
      await _api.get('/publico/config') as Map<String, dynamic>;

  /// URL de arquivo servido pela API, ex.: /api/publico/cadastro/qrcode.png
  String _url(String caminho) => _api.urlArquivo(caminho);

  Future<void> _copiar(String texto, String aviso) async {
    await Clipboard.setData(ClipboardData(text: texto));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(aviso)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR code de cadastro')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _config,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('${snap.error}', style: const TextStyle(color: AppColors.danger)),
                  TextButton(
                    onPressed: () => setState(() => _config = _carregar()),
                    child: const Text('Tentar de novo'),
                  ),
                ]),
              ),
            );
          }
          final c = snap.data!;
          final link = c['urlFormulario'] as String;
          final pix = c['pix'] as Map<String, dynamic>?;
          final localhost = link.contains('localhost') || link.contains('127.0.0.1');

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Text('Novo doador? Escaneie!',
                          style: Theme.of(context).textTheme.titleLarge),
                      const SizedBox(height: 4),
                      const Text(
                        'Imprima este QR e deixe na igreja, nos eventos e nos folhetos. '
                        'Quem preencher já entra como doador.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 14),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 280),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Image.network(
                            _url('/api/publico/cadastro/qrcode.png?largura=600'),
                            errorBuilder: (_, __, ___) =>
                                const Center(child: Text('Não foi possível gerar o QR code')),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SelectableText(link, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _copiar(link, 'Link do formulário copiado.'),
                            icon: const Icon(Icons.link),
                            label: const Text('Copiar link'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _copiar(
                              _url('/api/publico/cadastro/qrcode.png?largura=1500&baixar=1'),
                              'Link da imagem copiado: abra no navegador para baixar e imprimir.',
                            ),
                            icon: const Icon(Icons.print_outlined),
                            label: const Text('QR para imprimir'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _copiar(
                              'Olá! Que alegria ter você com a Missão Santo Angelus. '
                              'Faça seu cadastro de doador por aqui: $link',
                              'Mensagem copiada: cole no WhatsApp da pessoa.',
                            ),
                            icon: const Icon(Icons.chat_outlined),
                            label: const Text('Mensagem p/ WhatsApp'),
                          ),
                        ],
                      ),
                      if (localhost)
                        const Padding(
                          padding: EdgeInsets.only(top: 12),
                          child: Text(
                            'Atenção: o link usa "localhost" e só abre neste computador. '
                            'Para o celular abrir, defina CADASTRO_URL (ou PUBLIC_URL) na API '
                            'com o endereço público ou o IP da rede.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.orange, fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.pix, color: AppColors.primary),
                  title: Text(pix == null ? 'PIX não configurado' : 'PIX no formulário'),
                  subtitle: Text(pix == null
                      ? 'Defina PIX_CHAVE, PIX_NOME e PIX_CIDADE na API para o formulário mostrar o QR do PIX.'
                      : 'Chave ${pix['chave']} · ${pix['nome']}'),
                  trailing: pix == null
                      ? null
                      : IconButton(
                          tooltip: 'Copiar PIX copia e cola',
                          icon: const Icon(Icons.copy),
                          onPressed: () => _copiar(
                            pix['copiaECola'] as String,
                            'PIX copia e cola copiado.',
                          ),
                        ),
                ),
              ),
              const Card(
                child: ListTile(
                  leading: Icon(Icons.info_outline, color: AppColors.primary),
                  title: Text('O que acontece depois'),
                  subtitle: Text(
                    'O cadastro aparece em Doadores (origem "via QR code"). '
                    'Se a pessoa informou um valor ou itens, entra uma doação PENDENTE '
                    'em Doações: confirme quando o PIX ou os itens chegarem, e a contagem '
                    'dos lembretes começa.',
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

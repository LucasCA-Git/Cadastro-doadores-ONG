import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../providers/auth_provider.dart';

/// Recuperação de senha em dois passos:
/// 1. informa o e-mail e recebe um código de 6 dígitos;
/// 2. digita o código e a nova senha.
///
/// Ao concluir, volta para o login devolvendo a mensagem de sucesso.
class EsqueciSenhaScreen extends StatefulWidget {
  const EsqueciSenhaScreen({super.key, this.emailInicial = ''});

  final String emailInicial;

  @override
  State<EsqueciSenhaScreen> createState() => _EsqueciSenhaScreenState();
}

class _EsqueciSenhaScreenState extends State<EsqueciSenhaScreen> {
  final _formEmail = GlobalKey<FormState>();
  final _formCodigo = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.emailInicial);
  final _codigo = TextEditingController();
  final _senha = TextEditingController();
  final _confirmacao = TextEditingController();

  bool _codigoEnviado = false;
  bool _carregando = false;
  bool _senhaVisivel = false;
  String? _aviso;
  String? _erro;

  @override
  void dispose() {
    for (final c in [_email, _codigo, _senha, _confirmacao]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _executar(Future<void> Function() acao) async {
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      await acao();
    } catch (e) {
      if (mounted) setState(() => _erro = e.toString());
    }
    if (mounted) setState(() => _carregando = false);
  }

  Future<void> _pedirCodigo() async {
    if (!_formEmail.currentState!.validate()) return;
    await _executar(() async {
      final msg = await context.read<AuthProvider>().esqueciSenha(_email.text.trim());
      if (!mounted) return;
      setState(() {
        _codigoEnviado = true;
        _aviso = msg;
      });
    });
  }

  Future<void> _redefinir() async {
    if (!_formCodigo.currentState!.validate()) return;
    await _executar(() async {
      final msg = await context.read<AuthProvider>().redefinirSenha(
            _email.text.trim(),
            _codigo.text.trim(),
            _senha.text,
          );
      if (mounted) Navigator.of(context).pop(msg);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Recuperar senha')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                child: _codigoEnviado ? _passoCodigo(context) : _passoEmail(context),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _passoEmail(BuildContext context) {
    return Form(
      key: _formEmail,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.lock_reset, size: 48, color: AppColors.primary),
          const SizedBox(height: 12),
          Text('Esqueceu a senha?', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Informe o e-mail do seu acesso. Vamos enviar um código de 6 números.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            decoration: const InputDecoration(
              labelText: 'E-mail',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (v) =>
                (v == null || !v.contains('@')) ? 'Informe um e-mail válido' : null,
            onFieldSubmitted: (_) => _pedirCodigo(),
          ),
          ..._mensagens(),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _carregando ? null : _pedirCodigo,
            child: _botao('Enviar código'),
          ),
        ],
      ),
    );
  }

  Widget _passoCodigo(BuildContext context) {
    return Form(
      key: _formCodigo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(Icons.mark_email_read_outlined, size: 48, color: AppColors.primary),
          const SizedBox(height: 12),
          Text('Nova senha', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Digite o código enviado para ${_email.text.trim()}. Ele vale por 15 minutos.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _codigo,
            keyboardType: TextInputType.number,
            maxLength: 6,
            autofillHints: const [AutofillHints.oneTimeCode],
            decoration: const InputDecoration(
              labelText: 'Código',
              prefixIcon: Icon(Icons.pin_outlined),
              counterText: '',
            ),
            validator: (v) =>
                RegExp(r'^\d{6}$').hasMatch(v?.trim() ?? '') ? null : 'O código tem 6 números',
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _senha,
            obscureText: !_senhaVisivel,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: 'Nova senha',
              prefixIcon: const Icon(Icons.lock_outline),
              helperText: 'Mínimo de 8 caracteres',
              suffixIcon: IconButton(
                tooltip: _senhaVisivel ? 'Ocultar senha' : 'Mostrar senha',
                icon: Icon(_senhaVisivel ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _senhaVisivel = !_senhaVisivel),
              ),
            ),
            validator: (v) =>
                (v == null || v.length < 8) ? 'Use pelo menos 8 caracteres' : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _confirmacao,
            obscureText: !_senhaVisivel,
            decoration: const InputDecoration(
              labelText: 'Repita a nova senha',
              prefixIcon: Icon(Icons.lock_outline),
            ),
            validator: (v) => v != _senha.text ? 'As senhas não conferem' : null,
            onFieldSubmitted: (_) => _redefinir(),
          ),
          ..._mensagens(),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: _carregando ? null : _redefinir,
            child: _botao('Salvar nova senha'),
          ),
          TextButton(
            onPressed: _carregando ? null : _pedirCodigo,
            child: const Text('Não recebi: enviar outro código'),
          ),
        ],
      ),
    );
  }

  Widget _botao(String texto) => _carregando
      ? const SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
        )
      : Text(texto, style: const TextStyle(fontWeight: FontWeight.w600));

  List<Widget> _mensagens() => [
        if (_aviso != null && _erro == null) ...[
          const SizedBox(height: 12),
          Text(_aviso!, style: const TextStyle(color: AppColors.success)),
        ],
        if (_erro != null) ...[
          const SizedBox(height: 12),
          Text(_erro!, style: const TextStyle(color: AppColors.danger)),
        ],
      ];
}

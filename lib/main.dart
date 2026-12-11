import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/api/api_client.dart';
import 'core/theme/app_theme.dart';
import 'data/api_repositories.dart';
import 'data/doador_repository.dart';
import 'providers/auth_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/doacoes_provider.dart';
import 'providers/doadores_provider.dart';
import 'providers/eventos_provider.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';

void main() {
  runApp(SantoAngelusApp(api: ApiClient()));
}

class SantoAngelusApp extends StatelessWidget {
  const SantoAngelusApp({super.key, required this.api});

  final ApiClient api;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider.value(value: api),
        Provider(create: (_) => LembreteRepository(api)),
        ChangeNotifierProvider(create: (_) => AuthProvider(api)..iniciar()),
        ChangeNotifierProvider(
          create: (_) => DoadoresProvider(ApiDoadorRepository(api)),
        ),
        ChangeNotifierProvider(
          create: (_) => DoacoesProvider(DoacaoRepository(api)),
        ),
        ChangeNotifierProvider(
          create: (_) => DashboardProvider(DashboardRepository(api)),
        ),
        ChangeNotifierProvider(
          create: (_) => EventosProvider(EventoRepository(api)),
        ),
      ],
      child: MaterialApp(
        title: 'Santo Angelus - Doadores e Doações',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const _PortaoAutenticacao(),
      ),
    );
  }
}

/// Mostra o login enquanto não houver sessão; depois, o painel.
class _PortaoAutenticacao extends StatelessWidget {
  const _PortaoAutenticacao();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (auth.iniciando) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return auth.logado ? const HomeScreen() : const LoginScreen();
  }
}

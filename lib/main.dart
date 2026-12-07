import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/auth_repository.dart';
import 'data/sqlite_doador_repository.dart';
import 'providers/auth_provider.dart';
import 'providers/doadores_provider.dart';
import 'screens/auth_gate.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SantoAngelusApp());
}

class SantoAngelusApp extends StatelessWidget {
  const SantoAngelusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AuthProvider(AuthRepository()),
        ),
        ChangeNotifierProvider(
          create: (_) => DoadoresProvider(SqliteDoadorRepository()),
        ),
      ],
      child: MaterialApp(
        title: 'Santo Angelus - Cadastro de Doadores',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const AuthGate(),
      ),
    );
  }
}

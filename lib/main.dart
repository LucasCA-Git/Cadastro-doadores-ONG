import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/doador_repository.dart';
import 'providers/doadores_provider.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const SantoAngelusApp());
}

class SantoAngelusApp extends StatelessWidget {
  const SantoAngelusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => DoadoresProvider(LocalDoadorRepository()),
        ),
      ],
      child: MaterialApp(
        title: 'Santo Angelus - Cadastro de Doadores',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const HomeScreen(),
      ),
    );
  }
}

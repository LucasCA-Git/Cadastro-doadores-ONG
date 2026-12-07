import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/app_theme.dart';
import 'data/firebase_doador_repository.dart';
import 'firebase_options.dart'; // gerado pelo comando `flutterfire configure`
import 'providers/doadores_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SantoAngelusApp());
}

class SantoAngelusApp extends StatelessWidget {
  const SantoAngelusApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Escuta o login: sem usuário -> tela de login; com usuário -> app.
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        final aguardando =
            snapshot.connectionState == ConnectionState.waiting;
        final usuario = snapshot.data;

        return MultiProvider(
          // A chave muda quando o usuário entra/sai: o app é recriado do
          // zero, sem dados nem telas do usuário anterior em memória.
          key: ValueKey(usuario?.uid),
          providers: [
            // Para voltar a usar os dados de exemplo sem Firebase, troque
            // por `DoadoresProvider(InMemoryDoadorRepository())`.
            // O provider só é criado (e só busca dados) depois do login.
            ChangeNotifierProvider(
              create: (_) => DoadoresProvider(FirebaseDoadorRepository()),
            ),
          ],
          child: MaterialApp(
            title: 'Santo Angelus - Cadastro de Doadores',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            home: aguardando
                ? const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  )
                : usuario == null
                    ? const LoginScreen()
                    : const HomeScreen(),
          ),
        );
      },
    );
  }
}

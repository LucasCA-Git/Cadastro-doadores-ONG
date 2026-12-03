# Santo Angelus — Cadastro de Doadores

Projeto base em **Flutter/Dart** (web + mobile, mesmo código-fonte) para o
Trabalho Acadêmico de apoio tecnológico à ONG **Santo Angelus**.

O módulo permite cadastrar, consultar, editar e remover doadores. Os
cadastros ficam armazenados no navegador ou dispositivo atual e sobrevivem
ao recarregamento da página. A lista começa com registros de demonstração.

![Tela figma](img/preview_telas_doadores.png)

## O que já funciona

- Painel inicial responsivo com indicadores de doadores cadastrados, ativos e ativos mensais;
- Cadastro de doador (nome, telefone, e-mail, endereço, tipo de doação,
  frequência, valor estimado, observações, status ativo/inativo);
- Busca por nome, e-mail ou telefone, com filtros de situação e tipo de doação;
- Edição e remoção de um doador;
- Identidade visual provisória (cores bordô/dourado inspiradas no
  material institucional da ONG) — pronta para ser substituída pelo
  Figma oficial (ver `lib/core/theme/`).

## Como rodar

Pré-requisito: [Flutter SDK 3.50.1](https://docs.flutter.dev/get-started/install).

```bash
flutter pub get
flutter run -d chrome
```

## APK Android

Com o JDK e o SDK Android configurados no Flutter, gere um APK de teste:

```bash
flutter build apk --debug
```

O arquivo será criado em `build/app/outputs/flutter-apk/app-debug.apk`.

## Vercel

O arquivo `vercel.json` configura o build do projeto. O script de build
usa o Flutter 3.50.1 e gera os arquivos estáticos em `build/web`.
Para compilar a versão web instalável localmente, execute:

```bash
flutter build web --release --no-web-resources-cdn --web-content-hash
```

A instalação pelo navegador usa `web/manifest.json`. O service worker
prepara a versão web para uso offline depois do primeiro acesso online via
HTTPS ou localhost.

## Estrutura de pastas

```
lib/
  core/theme/         # cores e tema visual (placeholder da identidade da ONG)
  models/             # modelos de dados (Doador, enums)
  data/                # armazenamento local dos cadastros
  providers/           # estado da aplicação (Provider/ChangeNotifier)
  screens/             # telas (home, doadores)
  widgets/             # componentes reutilizáveis
  main.dart            # ponto de entrada do app
```

## Próximos passos (ver documentação completa do projeto)

1. Adicionar um banco de dados compartilhado
   (Firebase Firestore ou API própria + PostgreSQL);
2. Aplicar a identidade visual definitiva a partir do protótipo Figma;
3. Autenticação/login para os voluntários responsáveis pelo cadastro;
4. Módulo de beneficiários (Colo de Mãe, Missão de Rua, Caminhando na
   Fé, Taekwondo) e relatórios.

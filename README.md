# Santo Angelus — Doadores, Doações e Eventos

Sistema da Missão Católica **Santo Angelus** para controlar doadores, doações
e campanhas pelo WhatsApp. App em **Flutter** (web + Android/iOS, mesmo
código) e API em **NestJS + PostgreSQL** (em container).

![Tela figma](img/preview_telas_doadores.png)

## O que o sistema faz

| Módulo | Resumo |
|---|---|
| **Dashboard** | Arrecadação por dia, semana, mês ou ano; ticket médio; doações por tipo e status; maiores doadores; doadores recorrentes sem doar há 45 dias. |
| **Doações** | Cada doação tem doador, data, tipo (valor, itens como cesta básica, serviço), forma de pagamento e evento. Status pendente, confirmada ou cancelada (com motivo). Nada é apagado, e todo ajuste fica na auditoria. |
| **Doadores** | Cadastro manual ou pelo **Google Forms** (vai direto para a API). Mostra primeira e última doação, total e periodicidade real. |
| **Lembretes** | A partir da doação, conta a frequência escolhida (semanal, mensal...) e, na data, envia um lembrete pelo WhatsApp. O lembrete passa pela aprovação do admin, ou sai sozinho se o admin aprovou o envio automático daquele doador. |
| **Eventos** | Campanhas (ex.: Domingo da Misericórdia) com **imagem**, **oração** e pedido. Podem ser disparadas na hora ou ficar salvas com envio automático **toda semana**, **todo ano** (Natal) ou em **datas específicas**. |

Detalhes de requisitos e arquitetura: [`_bmad-output/planning-artifacts/`](_bmad-output/planning-artifacts/).

## Como rodar

### 1. Banco e API (Docker)

```bash
cp backend/.env.example backend/.env   # edite JWT_SECRET, ADMIN_EMAIL, ADMIN_PASSWORD...
docker compose up -d --build
```

- A API sobe em `http://localhost:3000/api` e aplica as migrações sozinha.
- O primeiro login é o `ADMIN_EMAIL` / `ADMIN_PASSWORD` do `.env`.
- Dados de exemplo para apresentar o dashboard (não use em produção), rodando no seu computador com o banco do Docker:
  `cd backend && npm install && npm run seed` (o `DATABASE_URL` do `.env.example` já aponta para `localhost:5433`).

Sem Docker, com um PostgreSQL próprio:

```bash
cd backend
npm install
npx prisma migrate deploy
npm run seed        # opcional
npm run start:dev
```

### 2. App Flutter

```bash
flutter create .          # gera android/, ios/, web/ para a sua versão do Flutter
flutter pub get
flutter run -d chrome --dart-define=API_URL=http://localhost:3000/api
# Emulador Android: --dart-define=API_URL=http://10.0.2.2:3000/api
```

## WhatsApp (Cloud API da Meta)

Sem `WHATSAPP_TOKEN` a API funciona em **modo simulação**: registra tudo como
enviado, mas não manda nada. Para enviar de verdade:

1. Crie o app na Meta, com WhatsApp Business verificado, e preencha
   `WHATSAPP_TOKEN`, `WHATSAPP_PHONE_NUMBER_ID`, `WHATSAPP_APP_SECRET` e
   `WHATSAPP_VERIFY_TOKEN`.
2. Webhook de status: `https://SEU_DOMINIO/api/webhooks/whatsapp`, campo `messages`.
3. Aprove os templates (categoria Marketing, idioma pt_BR):

| Template | Cabeçalho | Corpo |
|---|---|---|
| `convite_evento_doacao` | Imagem (se o evento tiver imagem) | `{{1}}` nome, `{{2}}` evento, `{{3}}` oração (se o evento tiver oração) |
| `lembrete_doacao` | — | `{{1}}` nome, `{{2}}` frequência (ex.: "mensal") |

> A Meta só aceita mensagens ativas por **template aprovado**. O texto que você
> digita no app serve de prévia e precisa ser igual ao do template. Se você
> quiser eventos com e sem imagem ou oração, crie um template para cada variação.

4. Para eventos com imagem, defina `PUBLIC_URL` (endereço público da API) para
   a Meta conseguir baixar o arquivo em `/uploads/...`.

## Automação (lembretes e eventos agendados)

Roda **dentro da API**, a cada 10 minutos (`AUTOMACAO_ATIVA=false` desliga).
Não precisa de um script Python separado: assim ela usa o mesmo banco, as
mesmas regras e a mesma fila de envio do resto do sistema. Pelo app, o admin
também pode rodar a automação na hora (botão ▶ em *Lembretes*).

**Lembretes.** Exemplo: João doou uma cesta básica hoje e escolheu doar toda semana.

1. Ao confirmar a doação, o próximo lembrete fica para daqui a 7 dias.
2. No dia, a automação cria o lembrete:
   - se o admin aprovou o envio automático do João, a mensagem sai sozinha;
   - se não aprovou, o lembrete fica em *Lembretes → Aguardando aprovação*.
3. Se o João avisar que prefere doar uma vez por mês, o admin abre o João,
   toca em **Alterar frequência / envio**, vê as novas datas e toca em **Aprovar**.
4. Cada nova doação confirmada recomeça a contagem. Cancelar uma doação volta a
   contagem para a doação anterior.

Só recebe quem está ativo, autorizou o WhatsApp e não é doador único.

**Eventos agendados.** Exemplos de agenda:

- todo domingo às 09:00;
- todo ano em 25/12;
- em datas específicas.

O evento fica salvo e, a cada data, dispara para o público do evento. Ninguém
recebe duas vezes na mesma data, e o painel mostra o histórico de cada envio.

## Esqueci minha senha

Na tela de login, **Esqueci minha senha** envia um código de 6 números para o
e-mail do usuário. O código vale por 15 minutos e aceita até 5 tentativas.
Trocar a senha encerra as sessões abertas em outros aparelhos.

- Configure `SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS` e `SMTP_FROM` no `backend/.env`
  (ex.: Gmail com senha de app, ou o SMTP do provedor da ONG).
- Sem SMTP, o código aparece no log: `docker compose logs api`.
- Se o admin perder o acesso ao e-mail, redefina direto no servidor:

```bash
docker compose exec api node dist/cli/redefinir-senha.js admin@santoangelus.org NovaSenhaForte123
```

## Cadastro pelo QR code (formulário web)

A pessoa nova não precisa do app: ela escaneia um QR code impresso, preenche o
formulário em `/cadastro` (nome, WhatsApp, como quer ajudar, frequência, valor
ou itens) e vê o **PIX da missão** com QR e "copia e cola". Ao enviar:

- telefone novo vira doador (origem "via QR code");
- o valor ou os itens informados entram como **doação pendente**, que o admin
  confirma quando o PIX ou os itens chegarem (e aí começa a contagem dos lembretes);
- telefone já cadastrado não tem os dados alterados (qualquer um pode digitar um número).

No app, **QR code de cadastro** mostra o QR, copia o link, o link da imagem em alta
resolução para imprimir e uma mensagem pronta para mandar no WhatsApp.

Configure no `backend/.env`:

| Variável | Para quê |
|---|---|
| `CADASTRO_URL` | Endereço que vai no QR. Sem ela, usa `PUBLIC_URL` + `/cadastro`. Para testar pelo celular na mesma rede, use o IP do computador (ex.: `http://192.168.0.10:3000/cadastro`). |
| `PIX_CHAVE`, `PIX_NOME`, `PIX_CIDADE` | PIX mostrado no formulário. Sem chave, o bloco do PIX não aparece. |

Proteções: campo invisível contra robôs e no máximo 5 envios a cada 10 minutos por IP.

> Prefere o Google Forms? Defina `CADASTRO_URL` com o link do formulário do Google
> e use a integração abaixo: o QR do app passa a apontar para ele.

## Google Forms

Veja [`integrations/google-forms/Code.gs`](integrations/google-forms/Code.gs).
Cole o script no editor do formulário e defina as propriedades `API_URL` e
`WEBHOOK_SECRET` (o mesmo `FORMS_WEBHOOK_SECRET` da API). Depois crie o gatilho
*Ao enviar formulário* para `aoEnviarFormulario`.

## Testes

```bash
cd backend && npm test     # agenda, periodicidade, telefone, mapeamento do Forms
flutter test               # modelos e formatadores
```

## Estrutura

```
backend/                  API NestJS + Prisma (PostgreSQL)
  prisma/                 schema, migrações e seed
  src/lembretes/          lembretes por frequência + aprovação
  src/eventos/            eventos, upload de imagem e disparo
  src/automacao/          tarefa a cada 10 min
integrations/google-forms Apps Script do formulário
lib/                      app Flutter (models, data, providers, screens, widgets)
docker-compose.yml        postgres + api
```

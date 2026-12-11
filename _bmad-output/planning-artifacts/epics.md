# Épicos e histórias

> Formato BMad · 2026-12-11. Status: ✅ implementado nesta entrega · ⏳ pendente.

## Épico 1 — Fundação (API + banco em container) · FR6
- ✅ **1.1** Como dev, quero subir `db` e `api` com `docker compose up` para ter o ambiente pronto.
  - AC: Postgres 16 com volume; API aplica as migrations ao iniciar; `GET /api/health` responde 200.
- ✅ **1.2** Como admin, quero fazer login para acessar o sistema.
  - AC: admin inicial criado a partir de `ADMIN_EMAIL`/`ADMIN_PASSWORD`; rotas protegidas exigem JWT.
- ✅ **1.3** Como dev, quero que o app Flutter use a API no lugar do repositório em memória.

## Épico 2 — Doações com data e doador · FR2, FR5
- ✅ **2.1** Registrar doação (doador, data, tipo, valor/itens, forma de pagamento, evento opcional) — nasce PENDENTE.
- ✅ **2.2** Confirmar ou cancelar (com motivo); doação nunca é apagada.
- ✅ **2.3** Auditoria de toda alteração, com histórico visível no detalhe da doação.
- ✅ **2.4** Resumo do doador: 1ª doação, última, total, quantidade e periodicidade observada.
- ✅ **2.5** Listar doações filtrando por status, doador, evento e período.

## Épico 3 — Dashboard do admin · FR1
- ✅ **3.1** Indicadores do período (arrecadado, nº de doações, doadores únicos, ticket médio).
- ✅ **3.2** Série por semana / mês / ano.
- ✅ **3.3** Quebra por tipo e status; top doadores; novos doadores.
- ✅ **3.4** Doadores recorrentes sem doar há mais de 45 dias.

## Épico 4 — Cadastro pelo Google Forms · FR3
- ✅ **4.1** Webhook `POST /api/integracoes/google-forms` com segredo, upsert por telefone e idempotência.
- ✅ **4.2** Script do Apps Script pronto para colar (`integrations/google-forms/Code.gs`) + passo a passo.
- ⏳ **4.3** Criar o formulário real no Google e configurar o gatilho (ação manual da ONG).

## Épico 5 — Eventos e disparo pelo WhatsApp · FR4
- ✅ **5.1** CRUD de eventos com filtro de público (ativos, tipo, frequência, só com consentimento).
- ✅ **5.2** Prévia do público e botão Disparar (sem repetir destinatário).
- ✅ **5.3** Envio pela WhatsApp Cloud API com template, throttle e modo dry-run.
- ✅ **5.4** Webhook de status da Meta (enviado, entregue, lido, falhou) com validação de assinatura.
- ✅ **5.5** Painel do evento: envios por status e doações vinculadas vs. meta.
- ⏳ **5.6** Conta WhatsApp Business verificada e template aprovado na Meta (ação manual da ONG).

## Épico 7 — Lembretes recorrentes e eventos agendados · FR4, FR5
- ✅ **7.1** Próximo lembrete do doador = última doação confirmada + frequência (semanal, mensal, trimestral, anual); recalculado ao confirmar ou cancelar doação.
- ✅ **7.2** Automação a cada 10 min gera os lembretes vencidos: vão para a fila de aprovação do admin, ou saem direto se o admin aprovou o envio automático daquele doador.
- ✅ **7.3** Admin troca a frequência do doador com prévia das novas datas e botão Aprovar (auditado).
- ✅ **7.4** Tela de lembretes: aprovar, ignorar, aprovar todos, histórico por status; contador na home.
- ✅ **7.5** Eventos com imagem (upload JPG/PNG/WEBP até 5 MB) e oração antes do pedido.
- ✅ **7.6** Eventos recorrentes salvos: toda semana (dia + hora), todo ano (ex.: Natal) ou datas específicas, com envio automático; cada data é uma ocorrência e ninguém recebe duas vezes na mesma.
- ⏳ **7.7** Templates `lembrete_doacao` e `convite_evento_doacao` (com cabeçalho de imagem e {{3}} oração) aprovados na Meta (ação manual da ONG).

## Épico 6 — Evoluções (backlog)
- ⏳ **6.1** Conciliação automática PIX/extrato bancário.
- ✅ **6.2** Agendamento de disparo para data/hora futura (entregue no Épico 7).
- ⏳ **6.3** Exportação CSV/PDF dos relatórios.
- ⏳ **6.4** Papéis granulares e convite de operadores pela interface.

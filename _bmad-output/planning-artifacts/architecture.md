# Arquitetura — Santo Angelus

> Versão 1.0 · 2026-12-11 · Formato BMad (revisar com `bmad-agent-architect`).

## Visão geral

```
 Google Forms ──(Apps Script, X-Webhook-Secret)──┐
                                                  ▼
 Flutter (web + Android/iOS) ──JWT──►  API NestJS  ──Prisma──►  PostgreSQL 16 (container)
                                          │   ▲
                         template msg ────┘   └──── status (webhook, X-Hub-Signature-256)
                                      WhatsApp Cloud API (Meta)
```

## Decisões (ADR resumido)

| # | Decisão | Motivo |
|---|---|---|
| 1 | **NestJS + TypeScript** | Módulos claros, validação com DTOs, ecossistema maduro. |
| 2 | **Prisma + PostgreSQL 16** | Migrations versionadas, tipos gerados, `date_trunc` para agrupar por semana/mês/ano. |
| 3 | **docker-compose** com `db` e `api` | “Banco em container por enquanto”; troca para banco gerenciado só muda `DATABASE_URL`. |
| 4 | **JWT simples** (admin semeado por env) | Suficiente para a v1; papéis `ADMIN` e `OPERADOR`. |
| 5 | **Fila de disparo em processo** (registros `EnvioMensagem` PENDENTE + worker com throttle) | Sem Redis na v1; o estado fica no banco, então um restart retoma de onde parou. |
| 6 | **Templates do WhatsApp** | Mensagem iniciada pela empresa exige template aprovado pela Meta. `WHATSAPP_DRY_RUN=true` simula o envio no desenvolvimento. |
| 7 | **Doação nunca é apagada** | Controle preciso: status + auditoria. |
| 8 | **Telefone normalizado em E.164 (55DDDNÚMERO)** e único | Chave de deduplicação entre Forms e app, e destino do WhatsApp. |

## Modelo de dados

- `Usuario` (id, nome, email, senhaHash, papel)
- `Doador` (id, nome, telefone único, email, endereço, tipoDoacao, frequencia, valorEstimado, ativo, origem APP|GOOGLE_FORMS, consentimentoWhatsapp, formsResponseId, dataCadastro)
- `Doacao` (id, doadorId, eventoId?, tipo, valor DECIMAL, descricaoItens, formaPagamento, dataDoacao, status PENDENTE|CONFIRMADA|CANCELADA, confirmadoPor/Em, motivoCancelamento)
- `Evento` (id, nome, descricao, dataEvento, mensagem, whatsappTemplate, idiomaTemplate, metaValor, status RASCUNHO|ENVIANDO|CONCLUIDO|CANCELADO, filtros)
- `EnvioMensagem` (eventoId+doadorId únicos, telefone, status, waMessageId, erro)
- `AuditLog` (entidade, entidadeId, acao, usuarioId, antes, depois)

## API (prefixo `/api`)

| Método | Rota | Uso |
|---|---|---|
| POST | `/auth/login` | Login → JWT |
| GET/POST/PATCH/DELETE | `/doadores` | CRUD (DELETE = inativar) |
| GET | `/doadores/:id/resumo` | 1ª doação, última, total, periodicidade |
| GET/POST/PATCH | `/doacoes` | Listar com filtros, registrar, editar (só PENDENTE) |
| POST | `/doacoes/:id/confirmar` · `/doacoes/:id/cancelar` | Controle de status |
| GET | `/doacoes/:id/historico` | Auditoria |
| GET | `/dashboard?de&ate&agrupamento=semana\|mes\|ano` | Indicadores |
| GET/POST/PATCH | `/eventos` | CRUD |
| GET | `/eventos/:id/publico` · `/eventos/:id/envios` · `/eventos/:id/resumo` | Painel |
| POST | `/eventos/:id/disparar` | Enfileira e envia |
| POST | `/integracoes/google-forms` | Webhook do Forms |
| GET/POST | `/webhooks/whatsapp` | Verificação e status da Meta |

## Flutter
- `ApiClient` (pacote `http`, base em `--dart-define=API_URL`, token em `shared_preferences`).
- Providers por módulo (`Auth`, `Doadores`, `Doacoes`, `Dashboard`, `Eventos`); repositório de doadores trocado de memória para API sem mexer nas telas.

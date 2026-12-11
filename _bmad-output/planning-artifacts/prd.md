# PRD — Gestão de Doadores e Doações · ONG Santo Angelus

> Versão 1.0 · 2026-12-11 · Formato BMad (escrito sem os agentes do bmad-method; revisar com `bmad-agent-pm` quando o plugin `bmad-toolbox` for atualizado).

## 1. Contexto

O app atual (Flutter, web + mobile) só cadastra doadores em memória. A ONG precisa:
saber **quem doou, quanto e quando**, acompanhar a recorrência (semanal, mensal, anual),
captar novos doadores por um **Google Forms** e **mobilizar a base em eventos**
(ex.: *Domingo da Misericórdia*) pelo WhatsApp.

## 2. Usuários

| Persona | Necessidade |
|---|---|
| **Admin da ONG** | Visão consolidada das doações, controle preciso (confirmar/cancelar com rastro), criar eventos e disparar convites. |
| **Operador/voluntário** | Registrar doações recebidas e consultar doadores. |
| **Doador** | Cadastrar-se uma única vez pelo Google Forms e receber convites dos eventos no WhatsApp. |

## 3. Requisitos funcionais

### FR1 — Dashboard do admin
- Totais do período: valor arrecadado (confirmado), nº de doações, doadores únicos, ticket médio.
- Série temporal agrupada por **semana / mês / ano**.
- Quebra por tipo de doação e por status; ranking de maiores doadores; novos doadores no período.
- Alerta de doadores recorrentes **sem doar há mais de N dias**.

### FR2 — Registro de doações com data e doador
- Cada doação tem doador, **data da doação**, tipo (financeira / itens / serviço), valor ou descrição dos itens, forma de pagamento e evento (opcional).
- Por doador: **data da primeira doação**, última doação, total doado, quantidade e **periodicidade observada** (semanal, mensal, anual, esporádica).

### FR3 — Cadastro inicial via Google Forms
- O doador preenche o formulário uma vez; um Google Apps Script envia a resposta para `POST /integracoes/google-forms`.
- A API valida um segredo compartilhado, normaliza o telefone e faz **upsert por telefone** (sem duplicar).
- Reenvio da mesma resposta é idempotente (`responseId`).
- Consentimento para contato pelo WhatsApp é obrigatório para entrar nos disparos (LGPD).

### FR4 — Eventos e disparos
- CRUD de eventos (nome, data, descrição, mensagem, template do WhatsApp, meta de arrecadação, filtro de público).
- Painel do evento: prévia do público, botão **Disparar**, acompanhamento por destinatário (pendente, enviado, entregue, lido, falhou) e doações vinculadas ao evento.
- Envio pela **WhatsApp Cloud API (Meta)** usando template aprovado; status atualizado via webhook.
- Um doador nunca recebe o mesmo evento duas vezes.

### FR5 — Controle preciso
- Doação nasce **PENDENTE** e só conta nos totais quando **CONFIRMADA**.
- Doações não são apagadas: são **CANCELADAS com motivo**.
- Toda criação, edição, confirmação e cancelamento grava **log de auditoria** (quem, quando, antes/depois).
- Valores em `DECIMAL(12,2)` (sem erro de ponto flutuante).

### FR6 — Plataformas e infraestrutura
- App Flutter único para web e Android/iOS, consumindo a API REST.
- PostgreSQL em container (docker-compose); API também containerizada.
- Login de admin com JWT.

## 4. Requisitos não funcionais
- LGPD: dados mínimos, consentimento registrado, segredo do webhook e token da Meta só em variáveis de ambiente.
- Disparos com limite de envio por segundo para não estourar a cota da Meta.
- API documentada no README do backend.

## 5. Fora do escopo (v1)
- Pagamento online / conciliação bancária automática (PIX via API).
- Módulo de beneficiários.
- Múltiplas organizações.

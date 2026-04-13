# Gabi eContrate — Ecosystem Map

Last updated: 2026-04-10

## Overview

Gabi is a WhatsApp AI agent for lead qualification at eContrate (e-commerce recruitment consultancy).
The system spans **10 N8N workflows** across 3 categories: core agent, tool sub-workflows, and operational automations.

```
┌──────────────────────────────────────────────────────────────────────┐
│                        WHATSAPP (Z-API)                              │
│                     inbound messages / media                         │
└──────────────────────┬───────────────────────────────────────────────┘
                       │
                       ▼
┌──────────────────────────────────────────────────────────────────────┐
│  [CORE] Agente eContrate (9dGEJcYa7LxTAwAs) — 166 nodes — ACTIVE   │
│                                                                      │
│  Webhook → Buffer/Dedup → Pre-processing → AI Agent1 (GPT-5.1)      │
│  → Post-processing → Send text/audio → Vácuo follow-up              │
│                                                                      │
│  AI Agent1 tools:                                                    │
│  ├─ Think (internal reasoning)                                       │
│  ├─ resumo_lead (N8N Data Table)                                     │
│  ├─ pegar_crm (ClickUp GET)                                         │
│  ├─ Base_eContrate (Google Docs knowledge base)                      │
│  ├─ tag_task (ClickUp tag)                                           │
│  ├─ temperamento_comportamental (JS code — behavioral profiling)     │
│  ├─ clickup_agente ──────────► [TOOL] Atualização CRM ClickUp       │
│  └─ google_calendar1 ───────► [TOOL] Agendamento Google Calendar     │
│                                         │                            │
│  Secondary agent: AI Agent (audio humanization for ElevenLabs TTS)   │
└──────────┬───────────────────────────────┬───────────────────────────┘
           │                               │
           ▼                               ▼
┌─────────────────────────┐  ┌──────────────────────────────────────┐
│ [TOOL] Atualização CRM  │  │ [TOOL] Agendamento Google Calendar   │
│ ClickUp                 │  │                                      │
│ d6j0bzfZwVJeCnMF        │  │ whj5x0keweg3Ffvo                    │
│ 83 nodes — ACTIVE       │  │ 77 nodes — ACTIVE                   │
│                         │  │                                      │
│ AI agents classify data │  │ AI agent manages calendar:           │
│ and update 13+ custom   │  │ create/edit/cancel/verify events     │
│ fields in ClickUp CRM   │  │ + no-show detection + reminders      │
└─────────────────────────┘  └──────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────┐
│ [TOOL] Distribuição de Agenda (uaKspJhxZpVwvlWG) — 10 nodes — OFF  │
│                                                                     │
│ Round-robin specialist assignment (Marília, Isabelle, Yasmin)        │
│ Redis index + cache (90d TTL) + Supabase Leads.especialista update  │
│ Returns: { nome, link_agenda }                                      │
│ NOTE: Currently INACTIVE — link-based scheduling replaced AI booking│
└─────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────┐
│  OPERATIONAL WORKFLOWS                                              │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │ [HOOK] Cadastro Lead Formulário (RJeYVsQLFLCXavoF) — ACTIVE  │  │
│  │ 10 nodes                                                      │  │
│  │ Webhook POST → clean phone → check duplicate → create lead    │  │
│  │ in Supabase (form_custom) + ClickUp (13 custom fields)        │  │
│  │ → notify Slack → link Supabase ↔ ClickUp via clickup_id       │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │ [CRON] Sincronização Tarefas ClickUp (fvp0uPOpUDsTikCf) —OFF │  │
│  │ 6 nodes — runs every 4 hours                                  │  │
│  │ Lists all ClickUp tasks → counts by status + loss reasons     │  │
│  │ → updates Supabase metrics table (id=33)                      │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │ [ERROR] FLUXO AVISO ERROR (BpDac30P5uiuebdC) — OFF           │  │
│  │ 25 nodes                                                      │  │
│  │ Error Trigger → format error → AI analysis → Slack alert      │  │
│  │ + N8N Data Table logging (dedup by execution ID)              │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │ [REMINDER] Notificação Lembrete (dlEjjVoT99BXOKme) — OFF     │  │
│  │ 23 nodes — hourly schedule                                    │  │
│  │ Check scheduled meetings → send reminders (1 day, 2h, 10min)  │  │
│  │ via WhatsApp + GPT message generation                         │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │ [TEST] Gabi 2.0 teste (4ekqrciVmtmCG00g) — OFF               │  │
│  │ [TEST] Gabi 2.0 teste (CwJlS0qqmhc5DqZq) — OFF               │  │
│  │ [BRANCH] Gabi eContrate (wdESrvgNJSZCPK7n) — OFF              │  │
│  │ [BACKUP] Agente eContrate (AcodUXQmlEFta3sq) — OFF            │  │
│  │ Dev/test copies — not documented (inactive)                    │  │
│  └───────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
```

## Workflow Registry

| # | Workflow | ID | Nodes | Status | Category |
|---|---|---|---|---|---|
| 1 | Agente eContrate | `9dGEJcYa7LxTAwAs` | 166 | **ACTIVE** | Core |
| 2 | [ECONTRATE] Tool — Atualização CRM ClickUp | `d6j0bzfZwVJeCnMF` | 83 | **ACTIVE** | Tool |
| 3 | [ECONTRATE] Tool — Agendamento Google Calendar | `whj5x0keweg3Ffvo` | 77 | **ACTIVE** | Tool |
| 4 | eContrate — Distribuição de Agenda | `uaKspJhxZpVwvlWG` | 10 | Inactive | Tool |
| 5 | [ECONTRATE] Hook — Cadastro Lead Formulário | `RJeYVsQLFLCXavoF` | 10 | **ACTIVE** | Operational |
| 6 | [ECONTRATE] Cron — Sincronização Tarefas ClickUp | `fvp0uPOpUDsTikCf` | 6 | Inactive | Operational |
| 7 | FLUXO AVISO ERROR | `BpDac30P5uiuebdC` | 25 | Inactive | Operational |
| 8 | Notificação Lembrete | `dlEjjVoT99BXOKme` | 23 | Inactive | Operational |
| 9 | Gabi 2.0 [teste] | `4ekqrciVmtmCG00g` | — | Inactive | Dev/Test |
| 10 | {BRANCH} Gabi eContrate | `wdESrvgNJSZCPK7n` | — | Inactive | Dev/Test |

## Tech Stack

| Layer | Technology |
|---|---|
| Orchestration | N8N Cloud (`ecommercepuro.app.n8n.cloud`) |
| LLM | OpenAI GPT-5.1 (temp 0.6) |
| WhatsApp | Z-API (gateway) — migration to WA Business API planned |
| CRM | ClickUp (OAuth2) — 13+ custom fields, tags, status pipeline |
| Database | Supabase (leads, mensagens, vacuo, metricas, custos, form_custom) |
| Cache/Memory | Redis (conversation memory, buffer dedup, locks, behavioral profiles, round-robin) |
| Calendar | Google Calendar API (3 specialists) |
| Knowledge Base | Google Docs |
| Audio | ElevenLabs TTS + OpenAI Whisper STT |
| Notifications | Slack |

## Data Flow Summary

1. **Lead enters** via form (Hook workflow → Supabase + ClickUp) or direct WhatsApp message
2. **Message received** → Z-API webhook → buffer dedup (Redis) → pre-processing (audio/image/text)
3. **AI Agent1** qualifies lead using 7-stage script + 8 tools → structured JSON output
4. **Post-processing** → save metrics/costs → update CRM → send response (text or audio via ElevenLabs)
5. **Vácuo system** monitors silence → 3 follow-up attempts (15min → 1h → 24h) → mark PERDIDO
6. **Scheduling** → specialist link via round-robin OR AI-managed Google Calendar booking

## External Dependencies

| Service | Used By | Credential Type |
|---|---|---|
| OpenAI | AI Agent1, AI Agent, humanization, no-show detection, reminder messages | API Key |
| Z-API | Main workflow (webhook + HTTP send) | API Key + Instance |
| Supabase | All workflows (data persistence) | API Key |
| Redis | Main workflow (memory, buffer, locks, profiles) | Connection string |
| ClickUp | Main + CRM tool + Hook + Cron | OAuth2 |
| Google Calendar | Agendamento workflow | OAuth2 |
| Google Docs | Main workflow (Base_eContrate tool) | OAuth2 |
| ElevenLabs | Main workflow (TTS) | API Key |
| Slack | Error workflow + Hook workflow | OAuth2/Bot Token |

## Documentation Index

| Document | Description |
|---|---|
| [ecosystem-map.md](ecosystem-map.md) | This file — full system overview |
| [workflows/main-agent.md](workflows/main-agent.md) | Core workflow: 166 nodes, all sections |
| [workflows/tool-clickup-agente.md](workflows/tool-clickup-agente.md) | CRM update sub-workflow |
| [workflows/tool-agendamento.md](workflows/tool-agendamento.md) | Scheduling sub-workflow |
| [workflows/tool-distribuicao-agenda.md](workflows/tool-distribuicao-agenda.md) | Round-robin specialist assignment |
| [workflows/hook-cadastro-lead.md](workflows/hook-cadastro-lead.md) | Form webhook → lead creation |
| [workflows/cron-sync-clickup.md](workflows/cron-sync-clickup.md) | Status metrics sync |
| [workflows/error-handler.md](workflows/error-handler.md) | Error notification system |
| [workflows/reminder.md](workflows/reminder.md) | Meeting reminder system |
| [system-prompt-v9.md](system-prompt-v9.md) | Full system prompt reference |
| [knowledge/](knowledge/) | Existing knowledge base (architecture, business rules, etc.) |

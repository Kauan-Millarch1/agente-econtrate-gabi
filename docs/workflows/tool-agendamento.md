# [TOOL] Agendamento Google Calendar

| Field | Value |
|---|---|
| **Workflow ID** | `whj5x0keweg3Ffvo` |
| **Name** | [ECONTRATE] Tool — Agendamento Google Calendar |
| **Status** | ACTIVE |
| **Total Nodes** | 77 |
| **Called By** | AI Agent1 via `google_calendar1` tool |
| **Trigger** | `When Executed by Another Workflow` (toolWorkflow) |

## Purpose

Manages all scheduling operations for lead meetings with eContrate specialists. Handles:
- Checking available time slots
- Creating new appointments
- Editing existing appointments
- Cancelling appointments
- Consulting existing appointments
- No-show detection and reminders

## Input Parameters

| Parameter | Source | Description |
|---|---|---|
| `email_lead` | fromAI | Lead's email address |
| `intenção` | fromAI | Action type: `criar_agendamento`, `editar_agendamento`, `excluir_agendamento`, `verificar_disponibilidade`, `consultar_agendamento` |
| `telefone_lead` | parametros node | Lead's phone (from main workflow) |
| `session_id` | auto | Phone or email fallback |
| `data_agendamento` | fromAI | Requested date/time |

## Architecture

```
execute_workflow_trigger
    ↓
AI Agent (GPT-5.1) ─── with tools:
    ├─ verificar_disponibilidade (Google Calendar — check slots)
    ├─ criar_agendamento (Google Calendar — create event)
    ├─ consultar_agendamentos (Google Calendar — list events)
    ├─ excluir_agendamento (Google Calendar — delete event)
    ├─ editar_agendamento (Google Calendar — update event)
    ├─ log_agendamento (Supabase — log action)
    ├─ Info_Lead (Supabase — get lead data)
    ├─ excluir_supabase (Supabase — remove log)
    └─ atualizar_supabase (Supabase — update log)
    ↓
Memory (Redis Chat Memory)
```

**Note:** Tools are triplicated (verificar_disponibilidade, verificar_disponibilidade1, verificar_disponibilidade2, etc.) — appears to be for different calendar accounts or redundancy.

## Secondary Features

### No-Show Detection

| Node | Type | Purpose |
|---|---|---|
| `Schedule Trigger` | scheduleTrigger | Periodic check for missed meetings |
| `Get many events` / 1 / 2 | googleCalendar | Fetch recent events from multiple calendars |
| `Filtragem_agendamentos` / 1 / 2 | code | Filter for no-shows |
| `Merge` | merge | Combine results from all calendars |
| `Message a model` | openAi | Generate no-show notification message |

### Webhook Endpoint

| Node | Type | Purpose |
|---|---|---|
| `Webhook` | webhook | External endpoint for calendar events/notifications |
| `Add a task tag` | clickUp | Tag ClickUp task based on calendar events |

## Google Calendar Configuration

- **Operation types:** Get many events, Create event, Update event, Delete event
- **Multiple calendar accounts** (3 sets of duplicated tools — likely one per specialist: Marília, Isabelle, Yasmin)
- **Event title format:** `Diagnóstico eContrate – Vaga: [job_title] – [lead_name] – [company_name]`

## Node List (77 nodes)

| Category | Nodes | Count |
|---|---|---|
| AI Agent + LLM + Memory | AI Agent, OpenAI Chat Model, Memory | 3 |
| Google Calendar tools (agent) | verificar/criar/consultar/excluir/editar × 3 | 15 |
| Supabase tools (agent) | log_agendamento, Info_Lead, excluir_supabase, atualizar_supabase | 4 |
| No-show detection | Schedule Trigger, Get many events × 3, Filtragem × 3, Merge, Message a model | 9 |
| Webhook + actions | Webhook, Add a task tag, HTTP Request | 3 |
| Data processing | Edit Fields × 5, Code × 6, Set, Switch, If | ~15 |
| Supabase data | Get a row × 3, various | ~8 |
| Sticky Notes | Sticky Note, Sticky Note1 | 2 |
| Other | No Operation, misc | ~18 |

## Known Issues

1. **Tool triplication** — 15 Google Calendar tools instead of 5 suggests manual duplication for multi-calendar support. This is fragile and hard to maintain.
2. **No-show detection is in the same workflow** — couples scheduling with monitoring, increasing complexity.
3. **Webhook endpoint** — unclear what triggers it externally.

# Agendamento — Distribuição de Links de Agenda

> **Last updated:** 2026-03-17
> **Status:** Production

---

## 1. Overview

The scheduling approach sends each specialist's Google Calendar booking link directly to the lead. The lead chooses their own time slot. This replaces the previous AI-driven scheduling (which tried to book directly on Google Calendar and was unreliable).

**Two components handle scheduling:**

| Component | Role |
|---|---|
| **Gabi (main workflow)** | Calls `enviar_link_agenda` when lead agrees to schedule, sends the link |
| **Sub-workflow: Distribuição de Agenda** | Returns the correct specialist link via round-robin + lead memory |

---

## 2. Specialists

| Index | Name | Email | Link |
|---|---|---|---|
| 0 | Marília Ribeiro | marilia.ribeiro@ecommercepuro.com.br | https://calendar.app.google/k1zaebjnZXMqecvb7 |
| 1 | Isabelle Faria | isabelle.faria@ecommercepuro.com.br | https://calendar.app.google/dFgksvRRMvBeFvqd6 |
| 2 | Yasmin Marcelino | yasmin.marcelino@ecommercepuro.com.br | https://calendar.app.google/3G2kaoXkuq86m7e17 |

**Round-robin order:** Marília → Isabelle → Yasmin → Marília → ...

---

## 3. Architecture

```
Lead confirms scheduling intent
  │
  ▼
Gabi calls tool: enviar_link_agenda(telefone)
  │
  ▼
Sub-workflow: eContrate — Distribuição de Agenda (ID: uaKspJhxZpVwvlWG)
  │
  ├─ Redis GET especialista:{telefone}
  │       │
  │  Already assigned? ─── YES ──→ parse cached data
  │       │
  │      NO
  │       │
  ├─ Redis GET round_robin:index (0 | 1 | 2, default 0)
  ├─ Code: map index → specialist, increment mod 3
  ├─ Redis SET round_robin:index (new value)
  ├─ Redis SET especialista:{telefone} (90d TTL)
  ├─ Supabase UPDATE Leads SET especialista
  │
  └─ Returns: { nome, link_agenda }

Gabi sends message with specialist name + link
Sets: acionar_agendamento: true, status_crm: agendado
```

---

## 4. Data Storage

### Redis Keys

| Key | Value | TTL |
|---|---|---|
| `round_robin:index` | `0`, `1`, or `2` | No expiry |
| `especialista:{telefone}` | `{"nome":"Marília Ribeiro","link":"..."}` | 90 days (7,776,000s) |

### Supabase — `Leads` Table

| Column | Type | Description |
|---|---|---|
| `especialista` | `text` | Name of the assigned specialist |

> **Note:** Add this column if it doesn't exist yet: Supabase Dashboard → Table Editor → Leads → Add Column → `especialista` (type: text, nullable).

---

## 5. Sub-workflow Nodes

| Node | Type | Function |
|---|---|---|
| `execute_workflow_trigger` | ExecuteWorkflowTrigger | Receives `telefone` input |
| `redis_buscar_especialista` | Redis GET | Check if lead already has an assigned specialist |
| `checar_especialista` | IF | Route: cached hit vs miss |
| `parsear_especialista_cached` | Code | Parse cached Redis JSON on HIT |
| `redis_buscar_index` | Redis GET | Get current round-robin index on MISS |
| `calcular_especialista` | Code | Map index to specialist, compute next index |
| `redis_salvar_index` | Redis SET | Save incremented index |
| `redis_salvar_especialista` | Redis SET | Save lead→specialist assignment (90d TTL) |
| `supabase_atualizar_especialista` | Supabase UPDATE | Save to Leads table (onError: continue) |
| `retornar_dados` | Set | Return `{ nome, link_agenda }` |

---

## 6. Integration with Gabi (Main Workflow)

### Tool: `enviar_link_agenda`

- **Node type:** `@n8n/n8n-nodes-langchain.toolWorkflow`
- **Calls:** Sub-workflow `uaKspJhxZpVwvlWG`
- **Input:** `telefone` — auto-pulled from `$('parametros').first().json['contato-wpp']`
- **Output:** `{ nome, link_agenda }`

### When Gabi uses it

From system prompt (Section 3.5):
> When the lead agrees to schedule a call. Call this tool, then send the returned link with the specialist's name in a natural message.

### After calling

- Set `acionar_agendamento: true` in output JSON
- Set `status_crm: agendado` in output JSON
- Tag the lead as `qualificado` via `tag_task` if not already done

### Example message Gabi sends

```
Perfeito! Aqui está o link da agenda da Marília para você escolher o melhor horário:
https://calendar.app.google/k1zaebjnZXMqecvb7 😊
```

---

## 7. Legacy Workflow

The previous scheduling workflow (`eContrate — Agendamento eContrate`, ID: `whj5x0keweg3Ffvo`) is **preserved but disconnected** from the main agent. It used an AI sub-agent to book directly on Google Calendar — unreliable in practice.

- The `google_calendar1` tool node still exists in the main workflow but has no connection to AI Agent1.
- The `Notificação Lembrete` workflow (ID: `dlEjjVoT99BXOKme`) is inactive — reminders via WhatsApp are a future enhancement.

---

## 8. Future Enhancements

| Enhancement | Priority | Notes |
|---|---|---|
| Reactivate WhatsApp reminders | Medium | Needs Google Calendar webhook to detect when lead actually books |
| Admin panel to reset round-robin | Low | Simple Redis SET via N8N manual trigger |
| Specialist availability toggle | Low | Temporarily skip a specialist if unavailable |

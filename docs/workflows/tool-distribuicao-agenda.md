# [TOOL] Distribuição de Agenda (Round-Robin)

| Field | Value |
|---|---|
| **Workflow ID** | `uaKspJhxZpVwvlWG` |
| **Name** | eContrate — Distribuição de Agenda |
| **Status** | INACTIVE |
| **Total Nodes** | 10 |
| **Called By** | AI Agent1 via `enviar_link_agenda` tool (when active) |
| **Trigger** | `When Executed by Another Workflow` |

## Purpose

Assigns a specialist to each lead using round-robin distribution. Returns the specialist's name and Google Calendar booking link. Caches the assignment in Redis so the same lead always gets the same specialist.

## Specialists

| Index | Name | Calendar Link |
|---|---|---|
| 0 | Marília Ribeiro | `https://calendar.app.google/k1zaebjnZXMqecvb7` |
| 1 | Isabelle Faria | `https://calendar.app.google/dFgksvRRMvBeFvqd6` |
| 2 | Yasmin Marcelino | `https://calendar.app.google/3G2kaoXkuq86m7e17` |

## Input

| Parameter | Description |
|---|---|
| `telefone` | Lead's phone number |

## Output

| Field | Description |
|---|---|
| `nome` | Assigned specialist name |
| `link_agenda` | Google Calendar booking link |

## Flow

```
execute_workflow_trigger
    ↓
redis_buscar_especialista (GET especialista:{telefone})
    ↓
checar_especialista (is cached?)
    ├─ YES → parsear_especialista_cached → retornar_dados
    └─ NO  → redis_buscar_index (GET round_robin:index)
                ↓
             calcular_especialista (pick by index, increment)
                ↓
             (parallel)
             ├─ redis_salvar_index (SET round_robin:index = next)
             ├─ redis_salvar_especialista (SET especialista:{tel} with 90d TTL)
             └─ supabase_atualizar_especialista (UPDATE Leads.especialista)
                ↓
             retornar_dados
```

## Redis Keys

| Key | Type | TTL | Purpose |
|---|---|---|---|
| `round_robin:index` | string (0/1/2) | none | Current specialist index |
| `especialista:{telefone}` | JSON string | 90 days | Cached assignment `{nome, link}` |

## Supabase Update

Updates `Leads.especialista` column with the specialist name for each new assignment.

## Status Note

This workflow is currently **INACTIVE**. The link-based scheduling approach (sending specialist's Google Calendar link directly) replaced the older AI-managed booking via `google_calendar1`. However, `google_calendar1` is still the active tool in the main workflow, suggesting this round-robin approach was tested but not fully deployed, or has been temporarily disabled.

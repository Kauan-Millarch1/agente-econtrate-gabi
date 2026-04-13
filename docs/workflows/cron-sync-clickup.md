# [CRON] Sincronização Tarefas ClickUp

| Field | Value |
|---|---|
| **Workflow ID** | `fvp0uPOpUDsTikCf` |
| **Name** | [ECONTRATE] Cron — Sincronização Tarefas ClickUp |
| **Status** | INACTIVE |
| **Total Nodes** | 6 |
| **Trigger** | Schedule — every 4 hours |

## Purpose

Periodically reads all ClickUp tasks and generates aggregate metrics: count by status and count by loss reason. Stores results in a Supabase metrics table.

## Flow

```
trigger_schedule_controle (every 4 hours)
    ↓
clickup_listar_tarefas (GET all tasks from list 901321791660)
    ↓
(parallel)
├─ calcular_contagem_por_status → atualizar_metricas_status
└─ calcular_contagem_motivo_perda → atualizar_metricas_motivos_perda
```

## Status Tracking

Counts tasks in each status:

| Status | Description |
|---|---|
| BASE | New lead, no engagement |
| EM CONTATO | First contact made |
| AGENDADO | Meeting scheduled |
| PROPOSTA | Proposal sent |
| FINALIZADO | Process complete |
| PERDIDO | Lead lost |
| ARQUIVADO | Archived |

## Loss Reason Tracking

Reads the "MOTIVO DE PERDA" custom field from ClickUp tasks and aggregates:
- Total tasks with loss reason selected
- Most selected loss reason
- Breakdown by reason

## Supabase Storage

Updates table `clickup`, row `id=33` with:

| Field | Value |
|---|---|
| `em_base` | Count of BASE tasks |
| `em_contato` | Count of EM CONTATO tasks |
| `agendado` | Count of AGENDADO tasks |
| (etc.) | All status counts |
| `total_motivos_perdas` | Total tasks with loss reasons |
| `motivo_mais_selecionado` | Most common loss reason |
| `motivos_perda_detalhes` | JSON breakdown |

## Notes

1. **Currently INACTIVE** — metrics are not being updated.
2. **Hardcoded row ID (33)** — fragile, depends on specific Supabase row existing.
3. **ClickUp rate limits** — fetching ALL tasks every 4 hours could hit API limits as task count grows.
4. **No historical tracking** — overwrites same row each time, no time-series data.

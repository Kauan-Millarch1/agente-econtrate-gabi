# [REMINDER] Notificação Lembrete

| Field | Value |
|---|---|
| **Workflow ID** | `dlEjjVoT99BXOKme` |
| **Name** | Notificação Lembrete |
| **Status** | INACTIVE |
| **Total Nodes** | 23 |
| **Trigger** | Schedule — every 1 hour (2 triggers) |

## Purpose

Sends automated WhatsApp reminders to leads who have scheduled meetings. Three reminder tiers:
1. **1 day before** — advance notice
2. **2 hours before** — preparation reminder
3. **10 minutes before** — final reminder

## Flow

```
Schedule Triggers (2 × hourly)
    ↓
Supabase: Get many rows (fetch scheduled leads)
    ↓
Switch (determine reminder tier by time until meeting)
    ├─ 1 day  → filtragem_dados  → Message a model (GPT generates message) → envio_1 dia  → Update Status 1 Day
    ├─ 6 hours → filtragem_dados1 → Message a model1 (GPT) → envio 2 horas → Update Status 6 Hours2
    └─ 10 min → filtragem_dados2 → Message a model2 (GPT) → envio 10 minutos → Update Status 6 Hours3
```

## Message Generation

Each reminder uses a separate `Message a model` (OpenAI) node to generate a personalized, natural-sounding reminder message. This ensures each reminder feels different and contextual.

## Supabase Integration

- **Read:** Fetches leads with upcoming meetings
- **Update:** Marks each reminder as sent to prevent duplicates
- Status tracking per reminder tier

## WhatsApp Send

Three `httpRequest` nodes send reminders via Z-API:
- `envio_1 dia` — 24h reminder
- `envio 2 horas` — 2h reminder  
- `envio 10 minutos` — 10min reminder

## Additional Logic

| Node | Purpose |
|---|---|
| `verificação 1 dia` | Code node — calculates time difference |
| `Definir próximo lembrete` | Code node — determines next reminder tier |
| `Switch1` | Routes by reminder status |

## Notes

1. **CURRENTLY INACTIVE** — No meeting reminders are being sent. This likely contributes to no-show rates.
2. **GPT for each reminder** — 3 separate GPT calls per reminder cycle adds cost. Template-based messages would be cheaper and faster.
3. **Two Schedule Triggers** — unclear why two hourly triggers exist (possibly different check logic).
4. **Z-API dependency** — uses same WhatsApp sending method as main workflow.
5. **No opt-out mechanism** — leads can't disable reminders.

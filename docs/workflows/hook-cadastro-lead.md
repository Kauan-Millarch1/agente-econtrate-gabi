# [HOOK] Cadastro Lead Formulário

| Field | Value |
|---|---|
| **Workflow ID** | `RJeYVsQLFLCXavoF` |
| **Name** | [ECONTRATE] Hook — Cadastro Lead Formulário |
| **Status** | ACTIVE |
| **Total Nodes** | 10 |
| **Trigger** | Webhook POST |

## Purpose

Receives form submissions (from website/landing page) and creates a new lead in both Supabase and ClickUp CRM. Notifies the team via Slack.

## Webhook

- **Method:** POST
- **Path:** `95d07eba-c296c-40f5-81bd-d4f090189c0f`
- **Expected payload:** `{ body: { name, email, telefone, empresa } }`

## Flow

```
trigger_webhook_formulario (POST)
    ↓
mapear_dados_formulario (extract name, email, telefone, empresa)
    ↓
limpar_telefone_lead (normalize phone + format created_at timestamp)
    ↓
buscar_leads_existentes (Supabase: form_custom WHERE telefone = ?)
    ↓
verificador_numero (check if lead already exists)
    ├─ EXISTS → fim_lead_duplicado (stop)
    └─ NEW →
        criar_lead_supabase (INSERT into form_custom)
            ↓
        criar_lead_crm (ClickUp: create task with 13 custom fields)
            ↓
        (parallel)
        ├─ atualizar_lead_id_clickup (UPDATE form_custom SET clickup_id)
        └─ slack_notificar_novo_lead (Slack: formatted new lead notification)
```

## Data Mapping

### Form → Supabase (form_custom table)

| Field | Source |
|---|---|
| `telefone` | `body.telefone` (cleaned) |
| `nome` | `body.name` |
| `empresa` | `body.empresa` |
| `email` | `body.email` |

### Form → ClickUp (custom fields)

The `criar_lead_crm` node creates a task in:
- **Team:** 455570
- **Space:** 90137529710
- **Folder:** 901314082353
- **List:** 901321791660

With custom fields mapped by ID (nome, empresa, email, telefone, etc.).

### Supabase ↔ ClickUp Link

After ClickUp task creation, the `clickup_id` is saved back to Supabase's `form_custom` table, establishing a bidirectional link.

## Slack Notification

Sends a formatted block message to channel `C0A898WF5ST` with:
- Lead name
- Company name
- Email
- Phone
- Creation timestamp

## Phone Normalization (limpar_telefone_lead)

```javascript
// Removes whitespace, newlines from phone
telefone = telefone.trim().replace(/[\r\n]/g, '');
// Formats timestamp to DD/MM/YYYY às HH:MM (no timezone conversion)
```

## Notes

1. **Duplicate check** is by phone number only — if the same person submits with different phone, a duplicate is created.
2. **Different Supabase table** — uses `form_custom`, NOT the main `Leads` table used by the agent. This is a **data fragmentation point**.
3. **No validation** on email format or empresa field.
4. The ClickUp task is created in the same list/space as the main agent's tasks.

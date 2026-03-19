# Database Schema & Data Layer

## Supabase (PostgreSQL)

### `Leads` table
| Column | Type | Purpose |
|---|---|---|
| nome_lead | TEXT | Lead's name |
| telefone | TEXT | Phone number (primary identifier) |
| email | TEXT | Email address |
| status | TEXT | BASE → EM CONTATO → QUALIFICADO → AGENDADO / PERDIDO. Default: 'BASE'. ⚠️ Was never created — run `analytics-setup.sql` to add. |
| perfil_comportamental | TEXT | Behavioral profile (tubarao/aguia/lobo/gato/neutro). NULL until triggered. Updated by `atualizar_perfil_lead` node after agent response. |
| created_at | TIMESTAMPTZ | Record creation |
| updated_at | TIMESTAMPTZ | Last update |

### Analytics Views

| View | Purpose | Query |
|---|---|---|
| `vw_perfil_distribuicao` | Count and % of leads per behavioral profile | `SELECT * FROM vw_perfil_distribuicao` |
| `vw_perfil_conversao` | Conversion rate (QUALIFICADO+AGENDADO) and loss rate per profile | `SELECT * FROM vw_perfil_conversao` |

See `docs/analytics-setup.sql` for DDL (run once in Supabase SQL Editor).

### `mensagens` table
- Message content, timestamp, phone, type (inbound/outbound)
- Written by post-processing loop after each agent response

### `Tasks` table
- Task metadata, message IDs, status tracking

### `agente_metricas` table
- Agent ID: "Gabi-eContrate"
- Messages processed, conversations count, conversions

### `execution_logs` table
- Workflow execution records for debugging and monitoring

### `agente_custos` table
- Cost tracking: prompt_tokens, completion_tokens, elevenlabs_tokens, created_at
- Updated per execution by `custo_elevenlabs` and token tracking nodes (`Code in JavaScript11` + `tokens e output`)

### `vacuo` table
| Column | Type | Purpose |
|---|---|---|
| telefone | TEXT (PK) | Lead's phone number |
| register_id | TEXT | Last message ID sent by agent |
| tentativa | INTEGER (default 0) | Follow-up attempt counter (0-3) |
| nome_lead | TEXT | Lead's name (for personalized messages) |
| clickup_task_id | TEXT | ClickUp task ID for CRM updates |
| status | TEXT (default 'ativo') | ativo / cancelado / esgotado |
| created_at | TIMESTAMPTZ | Record creation timestamp |
| updated_at | TIMESTAMPTZ | Last update timestamp |

Used by the vacuum method (v2.0). See `vacuo.md` for full flow documentation.

### `estudo_lead` (N8N Data Table — NOT Supabase)
- Conversation summaries per phone number
- Accessed by `resumo_lead` tool (read) and `Insert row` node (write)
- ⚠️ Data fragmentation: stored in N8N Data Tables instead of Supabase

---

## Redis Patterns

| Key Pattern | Operation | Purpose |
|---|---|---|
| `memoria:{phone}` | LangChain memory | Full conversation history (10k token window) |
| `followup_pendente:{phone}` | Get/Delete | Track pending follow-up state |
| `{phone}` → `{messageId}` | Set | Cache last message ID |
| `temperamento:{phone}` | Get/Set | Behavioral profile cache |
| `temperamento:chamado:{phone}` | Get/Set | Flag: behavioral analysis already triggered (TTL: 30 days) |
| Timestamp buffer keys | Set/Get (via `Redis_SET_ts`/`Redis_GET_ts`) | Message dedup/ordering |
| Message queue keys | Set/Get | Buffer multi-bubble responses for sequential sending |

---

## ClickUp CRM

### Custom Fields Managed by Agent
`nome_empresa`, `email`, `nivel_vaga`, `cargo`, `tipo_vaga`, `estado`, `faturamento`, `pessoas_time`, `campo_indicacao`, `valor_salario`, `ramo_empresa`, `vagas_abertas`, `perfil_comportamental`

### Conversation Logging
- User messages logged as: `👤: {message}`
- Agent responses logged as: `🤖: {response}`
- All logged as ClickUp task comments with timestamps

### Task Lifecycle
- Tasks looked up by phone number filter
- Tags applied: `qualificado`, `desqualificado`
- Tool workflows: `clickup_agente` (ID: `d6j0bzfZwVJeCnMF`) for field updates, `tag_task` for tagging

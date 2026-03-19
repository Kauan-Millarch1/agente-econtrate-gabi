# CLAUDE.md — Agente eContrate Gabi 1.0

## Project Overview

**Gabi** is a production WhatsApp AI agent (N8N) for lead qualification at **eContrate** (recruitment company for e-commerce). Receives leads from forms, qualifies via 7-stage script, manages CRM, and schedules appointments with human specialists.

**This agent is live in production.** Every change directly impacts real leads and revenue.

---

## Environment & Tooling

| Resource | Value |
|---|---|
| **N8N Instance** | `https://ecommercepuro.app.n8n.cloud` |
| **Workflow ID** | `9dGEJcYa7LxTAwAs` |
| **Workflow Name** | Agente eContrate |
| **Error Workflow ID** | `BpDac30P5uiuebdC` |
| **Workflow file** | `workflow.json` (~6,250 lines, 317 nodes) |

### MCP Tools (Real-time Workflow Access)
- `mcp__claude_ai_n8n__get_workflow_details` — Retrieve full workflow config by ID
- `mcp__claude_ai_n8n__search_workflows` — Search workflows by name
- `mcp__claude_ai_n8n__execute_workflow` — Execute a workflow

### Claude's Role
Claude acts as a **specialist in AI agent architecture**, responsible for:
- Evolving the agent's capabilities (prompts, tools, flows, integrations)
- **Maintaining this CLAUDE.md** and the `docs/` knowledge base
- Proposing improvements backed by analysis of the workflow and conversation data

---

## Key Conventions

- **Response format:** Agent outputs structured JSON (via Structured Output Parser) with `messages[]` — each string sent as a separate WhatsApp bubble with typing delay
- **Credential IDs are hardcoded** in workflow.json — never commit real credentials
- **All prompts and user-facing text are in Brazilian Portuguese** — code comments and docs stay in English
- **Node naming is in Portuguese** — e.g., `buscar_lead`, `enviar_mensagem_whatsapp`
- **Auxiliary tool workflows:**
  - Scheduling: `eContrate — Agendamento eContrate` (ID: `whj5x0keweg3Ffvo`)
  - CRM fields: `eContrate — ClickUp Agente` (ID: `d6j0bzfZwVJeCnMF`)

---

## Development Guidelines

- **workflow.json is machine-generated.** Target specific fields (`parameters`, `credentials`) — don't manually edit positions, IDs, or connection arrays unless you understand the N8N schema.
- **Always validate JSON** after edits — a syntax error prevents N8N from importing.
- **Before modifying prompts**, read the full current prompt and understand tool/downstream interactions.
- **Error handling:** Supabase/ClickUp nodes use `onError: continueRegularOutput` — **failures are silent**. Check logs separately.
- **Critical nodes** (high-impact changes): `AI Agent1` (main agent), `Webhook` (entry point), `enviar_mensagem_whatsapp` / `enviar_mensagem_whatsapp1` (WhatsApp sending), `Memória1` (Redis session key), `google_calendar1` (scheduling).

---

## Knowledge Base — When to Read Each File

| File | Read when... |
|---|---|
| `agent-architecture.md` | Modifying agent config, tools, memory, message flow, or tech stack |
| `prompt-engineering.md` | Changing system prompt, THINK-PLAN-ACT cycle, tool guidelines, or version history |
| `database-schema.md` | Working with Supabase tables, Redis keys, or ClickUp CRM fields |
| `business-rules.md` | Changing qualification logic, stages, pricing, or behavioral profiling |
| `n8n-patterns.md` | Adding/modifying N8N nodes, connections, or error handling patterns |
| `vacuo.md` | Touching the follow-up/vacuum system (3-attempt escalation flow) |
| `whatsapp-api.md` | WhatsApp Business API migration work |
| `clickup.md` | ClickUp integration details, CRM Manager SuperAgent design, field rules, system prompt |
| `salesforce.md` | Salesforce CRM migration work (NOT confirmed) |
| `../roadmap.md` | Strategic planning or initiative status |
| `../improvements.md` | Prioritizing next improvements (P0/P1/P2 backlog) |

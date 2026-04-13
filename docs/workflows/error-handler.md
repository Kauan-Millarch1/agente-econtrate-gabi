# [ERROR] Fluxo Aviso Error

| Field | Value |
|---|---|
| **Workflow ID** | `BpDac30P5uiuebdC` |
| **Name** | FLUXO AVISO ERROR |
| **Status** | INACTIVE |
| **Total Nodes** | 25 |
| **Trigger** | Error Trigger (workflow-level error handler) |

## Purpose

Catches errors from the main workflow (and potentially others), analyzes them with AI, deduplicates by execution ID, and sends formatted alerts to Slack.

## Flow

```
Error Trigger
    ↓
Edit Fields (extract error metadata)
    ↓
Aggregate (collect all error data)
    ↓
Code in JavaScript (format error details)
    ↓
Get row(s)1 (check N8N Data Table for duplicate)
    ↓
If1 (already reported?)
    ├─ YES → If2 → Update row(s)1 (increment count) or No Operation
    └─ NO  →
        AI Agent (GPT analysis of error)
            ↓
        Code in JavaScript2 (format AI analysis)
            ↓
        Edit Fields2 (prepare Slack message)
            ↓
        (parallel)
        ├─ Send a message (Slack: primary alert)
        ├─ Send a message2 (Slack: detailed analysis)
        └─ Insert row (log to Data Table)
```

## Components

### Error Analysis AI Agent

| Component | Config |
|---|---|
| `AI Agent` | LangChain agent |
| `OpenAI Chat Model` | GPT model |
| `Simple Memory` | Buffer window memory |

Analyzes the error context and provides:
- Root cause assessment
- Suggested fix
- Severity classification

### Deduplication

Uses N8N Data Table to track reported errors by execution ID:
- **New error** → Full analysis + Slack alert + log
- **Repeated error** → Increment counter, skip re-alerting

### Slack Notifications

Two Slack messages:
1. **Primary alert** — Error summary with workflow name, node, timestamp
2. **Detailed analysis** — AI-generated root cause and fix suggestion

## Notes

1. **CURRENTLY INACTIVE** — This is a critical gap. Production errors in the main workflow go completely unnoticed.
2. **AI-powered analysis** is a nice feature but adds latency and cost to error handling.
3. **Data Table storage** — error logs are in N8N Data Tables, not Supabase. Another fragmentation point.
4. **No severity-based routing** — all errors get the same treatment regardless of impact.

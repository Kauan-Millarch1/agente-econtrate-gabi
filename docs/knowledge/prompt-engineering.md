# Prompt Engineering Notes

## Current Version: 9.0

- Size: ~19,500 characters (~2,400 chars reduced from v8.0, 11% savings)
- Model: GPT-5.1, temperature=0.6

## Prompt Structure (10 sections)

1. **Identity & Absolute Rules** — Gabi as a person with personality (direct, warm, sharp) + anti-hallucination blocklist + brevity as absolute rule (max 1-2 sentences per bubble, ~80 chars)
2. **THINK-PLAN-ACT Cycle** — Condensed 3-step cycle (PROFILE merged into THINK) + reduced 5-item pre-send checklist (was 12)
3. **One Question Per Turn** — INVIOLABLE rule. Never ask multiple questions in a single response.
4. **Tool Usage Guidelines** — 7 active tools (`base_sdr` and `agendado` removed v9.0 — never existed as nodes)
5. **Human Tone Standards** — Banned phrases list **in Portuguese** (was English in v8.0 — root cause of robotic behavior) + positive opening pattern guide in PT-BR
6. **7-Stage Qualification Script** — Detailed script with humanization notes per stage
7. **CRM Management Rules** — status_crm: agendado set via output field (not phantom tool). NO-SHOW removed (agent can't detect).
8. **Behavioral Profiling** — Shark, Eagle, Wolf, Cat, Neutro detection and adaptation rules
9. **Objection Handling** — Strategies as mental models, not scripts
10. **Special Scenarios** — Edge cases, escalation paths, human handoff triggers

## Critical Patterns

- **Anti-hallucination blocklist**: Agent must NEVER fabricate company names, prices, success rates, or any data not from tools
- **One-question-per-turn**: Agent must ask exactly ONE question per response, never multiple
- **Banned phrases**: List of robotic/corporate phrases the agent must never use
- **Tool-first data access**: Agent must ALWAYS call pegar_crm before referencing lead data, never rely on memory alone
- **Immediate CRM saves**: Any collected data must be saved to CRM immediately, not batched

## Available Tools

| Tool | Type | Purpose |
|---|---|---|
| `Think` | toolThink | Structured reasoning (THINK-PLAN-ACT) — called EVERY turn |
| `resumo_lead` | dataTableTool | GET on `estudo_lead` table — conversation summaries by phone |
| `pegar_crm` | clickUpTool | Retrieve current lead/task data from CRM |
| `clickup_agente` | toolWorkflow (`d6j0bzfZwVJeCnMF`) | Update CRM custom fields |
| `google_calendar1` | toolWorkflow (`whj5x0keweg3Ffvo`) | Create/edit/delete appointments, check availability |
| `Base_eContrate` | googleDocsTool | Query eContrate knowledge base for service info |
| `tag_task` | clickUpTool | Add tags (qualificado/desqualificado) to CRM task |
| `temperamento_comportamental` | toolCode | Autonomous behavioral analysis via JavaScript (no external API) |

## Version History

| Version | Key Changes |
|---|---|
| 9.0 (current) | Banned phrases translated to PT-BR (was #1 robotic bug); brevity rule added (~80 chars/bubble); Gabi personality traits defined; pre-send checklist 12→5; `base_sdr` + `agendado` removed (never existed); NO-SHOW removed; all examples in PT; ~11% token reduction |
| 8.0 | First documented production version |

## Known Issues

- Prompt size (~19.5k chars) may approach model context limits with long conversations
- Banned phrases compliance needs ongoing monitoring

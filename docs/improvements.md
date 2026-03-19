# Improvements — Agente eContrate Gabi 1.0

Prioritized improvement ideas for the production WhatsApp AI agent.

---

## P0 — Critical

- **`base_sdr` tool ghost reference** — AI Agent1 system prompt references a `base_sdr` tool but NO corresponding node exists in the workflow. When the agent tries to call it, this likely causes a silent failure or wasted tool-call tokens. **Action:** investigate whether the tool should be implemented or the reference removed from the prompt.

- **Silent Supabase/ClickUp failures** — All Supabase and ClickUp nodes use `onError=continueRegularOutput`, meaning data writes can fail without any alert. Lead data, message logs, and CRM updates may be silently lost. **Action:** add an error notification flow (e.g., Slack/email alert on failure) and consider retry logic.

- **Structured Output Parser failure has no fallback** — The agent is expected to return a JSON array of message strings. If the output is malformed, the parser fails and there is no fallback path — the lead receives no response. **Action:** add error handling that sends a generic "please wait" message and logs the malformed output for debugging.

---

## P1 — High Priority

- ~~**Incomplete token tracking**~~ — **DONE (2026-03-13)** — `Code in JavaScript11` rewritten to capture final agent output tokens via 3 fallback paths (`tokenUsage`, `__metadata`, `response_metadata`). Set node `tokens e output` simplified to use pre-calculated values. Includes `_token_debug` field for validation (remove after confirming).

- ~~**Data fragmentation: `estudo_lead` summaries**~~ — **DONE (2026-03-13)** — `Insert row` now stores `$json.output` (agent's actual response) instead of `intermediateSteps[0].observation` (first tool observation). Data Table kept (not migrated to Supabase per user decision).

- ~~**Temperamento TTL validation**~~ — **DONE (2026-03-13)** — Fixed bug in `Code_verifica_temperamento`: was checking `redisData.propertyName` (never exists) instead of `redisData.value`. Cache was completely broken — temperamento tool called every message. Now correctly respects 30-day TTL.

- ~~**`base_sdr` implementation**~~ — **DONE (2026-03-13)** — Resolved by user (reference cleaned up).

---

## P2 — Medium Priority

### Prompt Engineering
- Refine THINK-PLAN-ACT cycle for fewer hallucinations
- Optimize one-question-per-turn compliance (currently violated in edge cases)

### Performance
- ~~Reduce response latency — typing delays + multi-bubble splits add up~~ — **DONE (2026-03-13)** — Randomized inter-bubble delay (1-3s instead of linear 0,2,4,6...) and dynamic typing indicator (3-9s based on message length instead of fixed 7s).
- Profile Redis memory retrieval times under load

### Conversation Quality
- Better handling of off-topic messages and non-qualification conversations
- More sophisticated follow-up timing logic (currently basic Redis-based)
- Enhanced handoff experience from stage 7 to human specialist

### Analytics
- Conversation quality scoring (automated evaluation of agent responses)
- Track which objection handling strategies lead to conversions
- ~~Monitor behavioral profile distribution and per-profile conversion rates~~ — **DONE (2026-03-16)** — Column `perfil_comportamental` added to `Leads` table. Node `atualizar_perfil_lead` (Supabase UPDATE) wired after AI Agent1 output (guarded by `if_tem_perfil` IF node). Views `vw_perfil_distribuicao` and `vw_perfil_conversao` created. Backfill workflow `[UTIL] backfill_perfil_comportamental` (ID: `7gEkX5X32oH773Eo`) available. **⚠️ Pending:** Run `docs/analytics-setup.sql` in Supabase SQL Editor to create column + views, then execute backfill workflow once.

### CRM Data Quality
- Improve field extraction accuracy from natural conversation (e.g., `faturamento` parsing)
- ~~Add validation before writing to ClickUp — prevent garbage data in custom fields~~ — **DONE (2026-03-13)** — Added `validar_campos_crm` Code node in `clickup_agente` external workflow (d6j0bzfZwVJeCnMF). Normalizes faturamento ("500k" -> "500000"), estados ("são paulo" -> "SP"), capitalizes names, cleans garbage values ("não sei" -> empty).
- ~~Implement duplicate lead detection and merging logic~~ — **DONE (2026-03-13)** — Added Redis processing lock (`processing:{phone}`, TTL 30s) before lead creation. Chain: `Redis_GET_lock` -> `Code_verificar_lock` -> `If_lock` -> `Redis_SET_lock`. Prevents race condition when 2 messages arrive simultaneously from same phone.

---

## Ideas Backlog

- Add conversation sentiment tracking (per-message and overall trend)
- A/B test different prompt versions with controlled traffic splitting
- Implement conversation handoff quality scoring (specialist feedback loop)
- Add multi-language support detection (some leads may speak Spanish)
- Implement lead scoring model based on conversation signals (engagement, response time, qualification depth)
- Explore streaming responses for lower perceived latency
- Build a prompt version control system (track prompt changes vs. conversion metrics)

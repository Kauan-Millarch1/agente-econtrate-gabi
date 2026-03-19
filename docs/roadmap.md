# Roadmap — Agente eContrate Gabi 1.0

## Status Board

| Initiative | Status | Priority | Notes |
|---|---|---|---|
| WhatsApp Business API Migration | Planned | High | Remove Z-API dependency, use official API |
| Salesforce CRM Migration | In evaluation (NOT CONFIRMED) | Medium | Corporate CRM consolidation — decision pending |
| Error Handling Improvements | Planned | High | Silent failures need alerting + fallback paths |
| Analytics Enhancement | Planned | Medium | Conversion rates, drop-off tracking, profiling metrics |

---

## Initiative Details

### 1. WhatsApp Business API **Migration**

**Current state:** Z-API acts as intermediary gateway — webhook for receiving, HTTP POST for sending.

**Motivation:** Remove dependency on third-party gateway, gain better reliability and official support. Official WhatsApp number already available.

**Affected nodes:**
- `Webhook` — receive endpoint (entry point for all messages)
- `enviar_mensagem_whatsapp` / `enviar_mensagem_whatsapp1` / `whatsapp2` / `whatsapp4` — send via HTTP Request
- `parametros` — payload parsing (extracts phone, name, message, type, audio/image URLs)

**Current Z-API endpoint pattern:**
```
https://api.z-api.io/instances/{instanceId}/token/{token}/send-text
```

**Migration checklist:**
- [ ] WhatsApp Business Account setup
- [ ] Webhook endpoint configuration (new payload format)
- [ ] Payload format adaptation in `parametros` node
- [ ] Message template registration (required for business-initiated conversations)
- [ ] Media handling changes (audio, image upload/download flow)
- [ ] Update all 4 send nodes to use official API endpoints
- [ ] Testing with all message types: text, audio, image
- [ ] Verify typing indicator / delivery receipt behavior
- [ ] Rollback plan if issues arise in production

---

### 2. Salesforce CRM Migration

> **Status: In evaluation — migration is NOT confirmed yet.**

**Current state:** ClickUp used as CRM via OAuth2 integration.

**Motivation:** Corporate CRM consolidation across the organization.

**Affected nodes (8 ClickUp nodes):**
- `Get many tasks` / `Get many tasks2` — lead lookup by phone
- `atualizar_conversa` / `atualizar_conversa2` / `atualizar_conversa3` / `atualizar_conversa5` — conversation logging
- `tag_em_contato` — status tagging
- `etiqueta transferido` — transfer tagging

**Affected tool workflows:**
- `clickup_agente` (workflow ID: `d6j0bzfZwVJeCnMF`) — CRM field updates from agent
- `pegar_crm` — retrieve current lead/task data
- `tag_task` — apply tags to tasks

**Custom fields to migrate (13):**
`nome_empresa`, `email`, `nivel_vaga`, `cargo`, `tipo_vaga`, `estado`, `faturamento`, `pessoas_time`, `campo_indicacao`, `valor_salario`, `ramo_empresa`, `vagas_abertas`, `perfil_comportamental`

**Key risks:**
- Conversation logging (ClickUp comments) needs a Salesforce equivalent (Chatter? Activity log?)
- Tag system (`qualificado` / `desqualificado` / `em contato`) needs mapping to Salesforce stages/statuses
- Lead lookup by phone must remain fast — critical path for every incoming message
- Two tool workflows need full rewrite for Salesforce API

---

### 3. Error Handling Improvements

**Current state:** Supabase and ClickUp nodes use `onError=continueRegularOutput` — failures are silent.

**Planned work:**
- Add alerting for Supabase write failures (leads, mensagens, metrics data at risk)
- Add alerting for ClickUp update failures (CRM data gaps)
- Add fallback path for malformed JSON output from AI Agent1 (Structured Output Parser failure)
- Review and expand error workflow (ID: `BpDac30P5uiuebdC`)
- Consider retry logic for transient database failures

---

### 4. Analytics Enhancement

**Current state:** Basic metrics in `agente_metricas` table (messages processed, conversations count, conversions).

**Planned additions:**
- Conversion rates segmented by behavioral profile (Shark, Eagle, Wolf, Cat, Neutro)
- Drop-off stage tracking (which of the 7 stages loses leads)
- Average qualification time (first message to scheduling)
- Objection handling effectiveness (which strategies convert)
- Profile distribution dashboard

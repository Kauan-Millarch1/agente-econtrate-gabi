# [CORE] Agente eContrate — Main Workflow

| Field | Value |
|---|---|
| **Workflow ID** | `9dGEJcYa7LxTAwAs` |
| **Name** | Agente eContrate |
| **Status** | ACTIVE (production) |
| **Total Nodes** | 166 |
| **Model** | GPT-5.1, temperature 0.6, maxRetries 2 |
| **System Prompt** | v9.0 (~20k chars) — see [system-prompt-v9.md](../system-prompt-v9.md) |
| **Error Workflow** | `BpDac30P5uiuebdC` (currently INACTIVE) |
| **N8N Instance** | `https://ecommercepuro.app.n8n.cloud` |

## Architecture Overview

The workflow is organized into **10 functional sections** (marked by Sticky Notes in the N8N canvas):

```
[1] WEBHOOK + VALIDATION
    ↓
[2] BUFFER/DEDUP (Redis)
    ↓
[3] PRE-PROCESSING (audio/image/text)
    ↓
[4] LEAD REGISTRATION (Supabase + ClickUp)
    ↓
[5] AI AGENT BRAIN (AI Agent1 + 8 tools)
    ↓
[6] POST-PROCESSING (metrics, costs, CRM)
    ↓
[7] SEND TEXT METHOD (bubble-by-bubble with typing delay)
    ↓
[8] SEND AUDIO METHOD (ElevenLabs TTS + humanization)
    ↓
[9] VÁCUO FOLLOW-UP (3-attempt escalation)
    ↓
[10] HUMAN HANDOFF (transfer to human agent)
```

---

## Section 1 — Webhook + Validation

**Sticky Note:** "—"
**Entry point:** Z-API webhook receives all WhatsApp messages.

| Node | Type | Purpose |
|---|---|---|
| `Webhook` | webhook | Receives POST from Z-API with message payload |
| `Verificação_numero` | code | Normalizes Brazilian phone numbers (removes country code duplication, validates length 12-13 digits) |
| `filtragem_grupo` | filter | Drops group messages — only processes individual chats |
| `parametros` | set | Extracts `contato-wpp`, `contato-name`, `mensagem`, `tipo` (text/audio/image/document) |

**Flow:**
```
Webhook → Verificação_numero → filtragem_grupo → parametros
                                                      ↓
                                              (parallel paths)
                                              ├─ Redis_GET_lock (lock check)
                                              └─ cancelar_vacuo (cancel active follow-up)
```

**Key detail:** Every incoming message immediately cancels any active vácuo (follow-up) for that phone number via `cancelar_vacuo`.

---

## Section 2 — Buffer / Dedup (Redis)

**Sticky Note:** "MÉTODO BUFFER"
**Purpose:** Prevents duplicate processing when leads send multiple messages in quick succession.

| Node | Type | Purpose |
|---|---|---|
| `Redis_GET_lock` | redis GET | Check if phone is already being processed |
| `Code_verificar_lock` | code | Evaluate lock state |
| `If_lock` | if | Branch: locked → drop / unlocked → proceed |
| `Redis_SET_lock` | redis SET | Acquire processing lock for this phone |
| `Redis_DEL_lock` | redis DEL | Release lock after response is sent |
| `buffer_set_ts` | code | Generate timestamp for dedup |
| `Redis_SET_ts` | redis SET | Store message timestamp |
| `Wait2` | wait | Short wait (~2-3s) for message batching |
| `Redis_GET_ts` | redis GET | Re-read timestamp after wait |
| `If_ts_match` | if | If timestamps match → this is the latest message, proceed. If not → newer message arrived, drop this one |
| `Redis3` | redis GET | Retrieve accumulated messages |
| `Redis5` | redis GET | Additional message retrieval |
| `CRIOU A MENSAGEM1` | redis SET | Store message for batching |

**Mechanism:**
1. Lock acquired per phone number
2. Message stored with timestamp
3. Wait ~2-3s
4. Re-check timestamp — if it changed, a newer message arrived → drop this execution
5. If timestamp matches, proceed with all accumulated messages
6. Lock released after full response cycle

---

## Section 3 — Pre-Processing

**Sticky Note:** "FILTRAGEM DE MENSAGEM (AUDIO OU TEXTO)"

| Node | Type | Purpose |
|---|---|---|
| `Switch7` | switch | Route by message type: text / audio / image+document |
| `openAI_audio` | openAi (Whisper) | Transcribe audio to text |
| `Analyze image` | openAi (GPT-4O vision) | Describe image content |
| `Extract from File` | extractFromFile | Extract text from documents |
| `imagem` | set | Prepare image data |
| `Edit Fields3` | set | Format audio transcription |
| `Edit Fields4` | set | Format image description |
| `Edit Fields1` | set | Format for text path |
| `Edit Fields2` | set | Format for no-op path |

**Flow:**
```
Switch7 (message type)
├─ text → Code in JavaScript3 → DELETE2 → Edit Fields → trocar
├─ audio → HTTP Request (download) → openAI_audio (Whisper STT) → atualizar_conversa2 → ...
└─ image/doc → imagem → Analyze image (GPT-4O) → Edit Fields4 → Merge
```

After pre-processing, all paths merge into a unified message format for the AI Agent.

---

## Section 4 — Lead Registration

**Sticky Note:** "Base de registro supabase" + "Registro CRM"

| Node | Type | Purpose |
|---|---|---|
| `buscar_lead` | supabase GET | Check if lead exists in Supabase |
| `cliente_existe?` | if | Branch: exists → get CRM data / new → create |
| `criar_lead` | supabase INSERT | Create new lead record |
| `Get many tasks` | clickUp | Find lead's ClickUp task by phone |
| `Switch3` | switch | Route by ClickUp task state (found/not found/multiple) |
| `atualizar_conversa` | clickUp | Log conversation in ClickUp comments |
| `pegar_id1` | set | Extract ClickUp task ID |
| `pegar_mensagem` | set | Prepare message for agent |

**Key behavior:** If lead doesn't exist in ClickUp, the flow still proceeds — the agent creates the task via `clickup_agente` tool during conversation.

---

## Section 5 — AI Agent Brain

**Sticky Note:** "CÉREBRO DO AGENTE"
**This is the core of the system.**

### Primary Agent: AI Agent1

| Component | Type | Config |
|---|---|---|
| `AI Agent1` | LangChain agent | promptType: define, hasOutputParser: true |
| `OpenAI Chat Model1` | LLM | GPT-5.1, temp 0.6, maxRetries 2 |
| `Memória1` | Redis Chat Memory | Key: `memoria:{phone}`, window-based |
| `Structured Output Parser` | outputParser | JSON schema with messages[], intencao_detectada, etc. |

**Input:** `{{ $('Merge').item.json.Mensagem }}` (preprocessed message text)

**System Prompt (v9.0):** Injected dynamically with:
- `{{ $json.instrucao_temperamento }}` — behavioral profile instructions (from Redis, if detected)
- `{{ $now }}` — current timestamp
- `{{ $json.id_clickup }}` — lead's ClickUp task ID

### Tools (8 connected)

| Tool | Type | Connection | Purpose |
|---|---|---|---|
| `Think` | toolThink | ai_tool | Structured THINK-PLAN-ACT reasoning before every response |
| `resumo_lead` | dataTable | ai_tool | Fetch conversation summaries from N8N Data Table `estudo_lead` |
| `pegar_crm` | clickUp GET | ai_tool | Read current CRM data (by task ID) |
| `clickup_agente` | toolWorkflow | ai_tool | Save/update CRM data → sub-workflow `d6j0bzfZwVJeCnMF` |
| `google_calendar1` | toolWorkflow | ai_tool | Schedule management → sub-workflow `whj5x0keweg3Ffvo` |
| `Base_eContrate` | googleDocs | ai_tool | Knowledge base (Google Doc) |
| `tag_task` | clickUp Tag | ai_tool | Apply qualificado/desqualificado tags |
| `temperamento_comportamental` | toolCode (JS) | ai_tool | Behavioral profile analysis (local, no API) |

### Behavioral Profiling Pre-Check

Before the agent runs, a deterministic check decides whether to inject profiling instructions:

| Node | Type | Purpose |
|---|---|---|
| `Redis_GET_temperamento` | redis GET | Check if profile already detected |
| `Redis_INCR_msg_count` | redis INCR | Increment message counter |
| `Code_verifica_temperamento` | code | Trigger profiling after 10+ messages OR 1000+ chars |

If profile exists in Redis → inject `instrucao_temperamento` into system prompt prefix.
If not yet detected and threshold met → agent will call `temperamento_comportamental` tool during this turn.

### Structured Output Schema

```json
{
  "messages": ["string"],           // WhatsApp bubbles to send
  "intencao_detectada": "enum",     // qualificacao|agendamento|duvida|candidato|objecao|fora_de_escopo|reagendamento|cancelamento
  "lead_qualificado": "boolean",
  "perfil_comportamental": "enum",  // tubarao|aguia|lobo|gato|neutro
  "acionar_agendamento": "boolean",
  "dados_agendamento": {
    "nome_lead": "string",
    "email_lead": "string",
    "data_agendamento": "string",
    "hora_agendamento": "string",
    "cargo": "string",
    "nome_empresa": "string"
  },
  "status_crm": "enum"             // base|qualificado|agendado|no_show|perdido|sem_alteracao
}
```

---

## Section 6 — Post-Processing

**Sticky Note:** "BASE DE REGISTRO MENSAGEM RECEBIDA"

After AI Agent1 responds, several parallel operations run:

| Node | Type | Purpose |
|---|---|---|
| `Code in JavaScript11` | code | Extract token usage (prompt + completion) from intermediateSteps |
| `tokens e output` | set | Format token counts and output data |
| `Insert row` | dataTable | Save conversation summary to `estudo_lead` |
| `if_tem_perfil` | if | Check if agent detected a behavioral profile |
| `atualizar_perfil_lead` | supabase UPDATE | Save profile to Leads table |
| `Redis_SET_temperamento` | redis SET | Cache profile in Redis (30d TTL) |
| `If6` | if | Branch by message type for cost tracking |
| `Update a row5` / `Update a row6` | supabase UPDATE | Update metrics (text vs audio counts) |
| `execução` | supabase INSERT | Log execution record |
| `Switch6` | switch | Route to text or audio cost tracking |
| `Code in JavaScript7/8` | code | Increment text/audio counters |
| `Get a row` / `If2` / `Create a row2` / `Update a row` | supabase | Upsert daily cost record |

### First Contact Detection

| Node | Type | Purpose |
|---|---|---|
| `Pegar_info` | supabase GET | Get lead info |
| `verificar_entrou_em_contato` | if | Check if this is first contact |
| `entrou_em_contato_true` | supabase UPDATE | Set `entrou_em_contato = true` |
| `If3` | if | Check if tag already applied |
| `tag_em_contato` | clickUp | Apply "em contato" tag to ClickUp task |

### Human Handoff Detection

| Node | Type | Purpose |
|---|---|---|
| `Message a model1` | openAi | GPT analyzes if lead wants human transfer (JSON output) |
| `Code in JavaScript2` | code | Parse transfer decision |
| `If12` | if | Branch: transfer → handoff / continue → normal flow |
| `Get many tasks2` | clickUp | Find task for tagging |
| `etiqueta transferido` | clickUp | Apply "transferido" tag |
| `mensagem transferencia para humano` | httpRequest | Send transfer notification via WhatsApp |

---

## Section 7 — Text Send Method

**Sticky Note:** "MÉTODO DE ENVIO TEXTO"

Sends messages as individual WhatsApp bubbles with realistic typing delays.

| Node | Type | Purpose |
|---|---|---|
| `Code in JavaScript1` | code | Split `messages[]` array into individual bubble items |
| `Split In Batches1` | splitInBatches | Process one bubble at a time |
| `total_mensagens` | code | Count total bubbles, track index |
| `selecionar_mensagem` | code | Pick current bubble + calculate dynamic typing delay (3-5s base + up to 4s for length) |
| `Tempo de mensagem1` | wait | Wait for calculated typing delay |
| `enviar_mensagem_whatsapp1` | httpRequest | Send individual bubble via Z-API |
| `incrementar_indice` | code | Move to next bubble |
| `If1` | if | Check if more bubbles remain |
| `Wait3` | wait | Small pause between bubbles |

**Typing delay formula:**
```javascript
baseTyping = 3 + Math.random() * 2;       // 3-5 seconds
lengthBonus = Math.min(msg.length / 80, 4); // up to 4s extra
delay = Math.round(baseTyping + lengthBonus);
```

---

## Section 8 — Audio Send Method

**Sticky Note:** "MÉTODO ENVIO AUDIO"

When the output includes audio (configurable), the response goes through humanization + TTS.

| Node | Type | Purpose |
|---|---|---|
| `AI Agent` | LangChain agent | Secondary agent — rewrites text for natural speech |
| `OpenAI Chat Model` | LLM | GPT-5.1 (no temperature override) |
| `Simple Memory` | bufferWindow | Short memory for humanization context |
| `Convert text to speech` | elevenLabs | ElevenLabs TTS conversion |
| `openAI_audio1` | openAi (Whisper) | Generate transcript of audio for CRM logging |
| `Extract from File` | extractFromFile | Extract audio binary for sending |
| `enviar_mensagem_whatsapp` | httpRequest | Send audio file via Z-API |
| `custo_elevenlabs` | supabase INSERT | Log ElevenLabs token cost |
| `audio_gerado` | supabase UPDATE | Update audio generation metrics |

**Audio humanization agent** system prompt: Rewrites agent text to sound like natural WhatsApp voice messages — adds speech markers (`<break>`), informal language (pra, tá, né), emotional intonation. Never creates new content, only reformulates.

---

## Section 9 — Vácuo Follow-Up System (v2.0)

**Sticky Note:** "MÉTODO DE VÁCUO v2.0"

Automated follow-up when leads go silent. Three escalating attempts before marking as lost.

| Node | Type | Purpose |
|---|---|---|
| `cancelar_vacuo` | supabase UPDATE | Cancel active follow-up (runs on EVERY incoming message) |
| `buscar_vacuo` | supabase GET | Check if follow-up record exists |
| `Message a model` | openAi | GPT-4.1-mini classifier: "vacuo" or "encerrar" |
| `Switch5` | switch | Route: vacuo → start follow-up / encerrar → stop |
| `vacuo_existe` / `vacuo_existe1` | if | Check if record exists |
| `resetar_vacuo` / `resetar_vacuo1` | supabase UPDATE | Reset existing record for new cycle |
| `criar_vacuo` / `criar_vacuo1` | supabase INSERT | Create new follow-up record |
| `espera_vacuo_1` | wait | Wait 15 minutes (attempt 1) |
| `espera_vacuo_2` | wait | Wait 1 hour (attempt 2) |
| `espera_vacuo_3` | wait | Wait 24 hours (attempt 3) |
| `ler_vacuo` | supabase GET | Re-read follow-up state after wait |
| `vacuo_ainda_ativo` | if | Check if follow-up is still active (lead may have responded) |
| `vacuo_cancelado` | noOp | Follow-up was cancelled (lead responded) |
| `verificar_limite` | if | Check attempt count (max 3) |
| `escolher_mensagem` | code | Select follow-up message based on attempt number |
| `verificar_status_final` | supabase GET | Race condition guard — re-verify before sending |
| `status_ainda_ativo` | if | Final check before send |
| `enviar_followup` | httpRequest | Send follow-up via Z-API |
| `incrementar_vacuo` | supabase UPDATE | Increment attempt counter |
| `tempo_por_tentativa` | switch | Route to next wait period by attempt number |
| `marcar_esgotado` | supabase UPDATE | Mark follow-up as exhausted |
| `atualizar_lead_perdido` | supabase UPDATE | Set lead status to PERDIDO |
| `followup_abortado` | set | Follow-up aborted (status changed externally) |

**Follow-up messages** (3 variations per attempt, randomly selected):
- Attempt 0: Casual check-in ("tá por aí?", "Conseguiu ver minha mensagem?")
- Attempt 1: Understanding busy state ("sei que a correria é grande!")
- Attempt 2: Final attempt ("não quero ser inconveniente", "se mudar de ideia")

**Safety mechanisms:**
1. `cancelar_vacuo` runs on every incoming message → prevents double-sending
2. `verificar_status_final` guard before each send → handles race conditions
3. `vacuo_ainda_ativo` check after each wait → detects if lead responded during wait

**Known issues:**
- Silent failures on `cancelar_vacuo` (onError=continueRegularOutput)
- Wait nodes vulnerable to N8N instance restarts
- No business hours restriction on follow-ups
- No per-attempt message variation beyond random selection

---

## Section 10 — Human Handoff

**Sticky Note:** "Transferir contato para humano"

| Node | Type | Purpose |
|---|---|---|
| `Message a model1` | openAi | Classify if lead explicitly requests human ("Quero falar com um humano") |
| `Code in JavaScript2` | code | Parse classification result |
| `If12` | if | Branch: transfer requested → handoff path |
| `Get many tasks2` | clickUp | Find lead's task |
| `etiqueta transferido` | clickUp | Apply "transferido" tag |
| `mensagem transferencia para humano` | httpRequest | Send notification message via WhatsApp |

**Trigger phrase:** Lead must type exactly "Quero falar com um humano" (instructed by agent when lead requests human contact).

---

## Node Count by Section

| Section | Nodes | % of Total |
|---|---|---|
| Webhook + Validation | 4 | 2% |
| Buffer / Dedup | 13 | 8% |
| Pre-Processing | 9 | 5% |
| Lead Registration | 8 | 5% |
| AI Agent Brain | 15 | 9% |
| Post-Processing | 28 | 17% |
| Text Send | 9 | 5% |
| Audio Send | 10 | 6% |
| Vácuo Follow-Up | 26 | 16% |
| Human Handoff | 6 | 4% |
| Sticky Notes | 10 | 6% |
| Other (merges, no-ops) | 28 | 17% |
| **Total** | **166** | **100%** |

---

## Error Handling

| Pattern | Where | Behavior |
|---|---|---|
| `onError: continueRegularOutput` | Supabase nodes, ClickUp nodes | Silent failure — no alerts, no retry |
| `retryOnFail: true` | AI Agent1 | Automatic retry on LLM failure |
| Error workflow (`BpDac30P5uiuebdC`) | Workflow-level setting | Currently **INACTIVE** — errors are not being reported |

**Risk:** Silent failures on Supabase/ClickUp mean data loss goes unnoticed. Combined with inactive error workflow, there is no alerting on failures.

---

## Credentials Used

| Credential | Type | Used By |
|---|---|---|
| OpenAI | API Key | AI Agent1, AI Agent, Message a model, Message a model1, openAI_audio, openAI_audio1, Analyze image |
| Z-API | API Key + Instance | Webhook, enviar_mensagem_whatsapp, enviar_mensagem_whatsapp1, enviar_followup, mensagem transferencia para humano |
| Supabase | API Key | All Supabase nodes (~20+) |
| Redis | Connection string | All Redis nodes (~15+) |
| ClickUp | OAuth2 | All ClickUp nodes (~10+) |
| ElevenLabs | API Key | Convert text to speech |
| Google Docs | OAuth2 | Base_eContrate |

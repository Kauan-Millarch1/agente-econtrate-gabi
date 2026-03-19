# Agent Architecture

## Tech Stack

| Service | Role | Integration Method |
|---|---|---|
| **N8N** | Workflow orchestration | Self-hosted instance |
| **OpenAI GPT-5.1** | Main LLM (LangChain agent) | LangChain node, temp=0.6 |
| **Z-API** | WhatsApp gateway (send/receive) | Webhook + HTTP POST |
| **Supabase** | PostgreSQL database (leads, messages, metrics) | N8N Supabase nodes |
| **Redis** | Fast memory (conversation history, message buffer, state) | N8N Redis nodes + LangChain memoryRedisChat |
| **ClickUp** | CRM (tasks, custom fields, conversation log) | N8N ClickUp nodes + OAuth2 |
| **Google Calendar** | Appointment scheduling | Tool workflow (separate N8N workflow) |
| **Google Docs** | Knowledge base (eContrate service docs) | LangChain Google Docs tool |
| **ElevenLabs** | Text-to-speech for audio responses | N8N ElevenLabs node |
| **OpenAI Whisper** | Audio transcription (incoming voice messages) | LangChain OpenAI node |
| **GPT-4O** | Image/OCR analysis (incoming images) | LangChain OpenAI node |

## Dual-Agent Pattern

### 1. AI Agent1 (Main) -- Lead Qualification Agent
- Model: GPT-5.1, temp=0.6, maxRetries=2
- Memory: Redis Chat Memory (key: `memoria:{phone}`, 10k token window)
- Output: Structured Output Parser (JSON schema)
- Tools: 8 tools (Think, resumo_lead, pegar_crm, clickup_agente, google_calendar1, Base_eContrate, tag_task, temperamento_comportamental)
- Note: `base_sdr` and `agendado` removed from prompt v9.0 — nodes never existed

### 2. AI Agent (Secondary) -- Audio Humanization
- Purpose: Converts text responses to natural-sounding speech prompts for ElevenLabs TTS
- Memory: Simple Buffer Window Memory
- Triggered only for audio responses

## Tool Orchestration

- **Think-first pattern**: Agent MUST call Think tool before every response (THINK-PLAN-ACT cycle)
- **CRM-immediate-save**: When agent collects data, it immediately calls clickup_agente to save fields
- **Lazy behavioral profiling**: temperamento_comportamental only triggered after 10+ messages OR 1000+ characters, with 30-day TTL cache via Redis

## Memory Architecture

| Layer | Storage | Key Pattern | TTL | Purpose |
|---|---|---|---|---|
| Conversation history | Redis | `memoria:{phone}` | — | Full chat context (10k tokens) |
| Behavioral profile | Redis | `temperamento:{phone}` | — | Cached profile result |
| Profile trigger flag | Redis | `temperamento:chamado:{phone}` | 30 days | Prevents re-analysis |
| Follow-up state | Redis | `followup_pendente:{phone}` | — | Pending follow-up tracking |
| Timestamp buffer | Redis | via `Redis_SET_ts`/`Redis_GET_ts` | — | Message dedup/ordering |
| Conversation summaries | N8N Data Table | `estudo_lead` | — | Lead conversation summaries |

## Structured Output Schema

The AI Agent1 output is parsed by Structured Output Parser with this schema:
- `messages` (array of strings) — Each string becomes a separate WhatsApp bubble
- `intencao_detectada` (string) — Detected lead intent
- `lead_qualificado` (boolean) — Whether lead is qualified
- `perfil_comportamental` (string) — Behavioral profile (Shark/Eagle/Wolf/Cat/Neutro)
- `acionar_agendamento` (boolean) — Whether to trigger scheduling
- `dados_agendamento` (object) — Scheduling data if applicable
- `status_crm` (string) — CRM status to update

## Pre-processing Pipeline

```
Webhook (Z-API) -> parametros (extract fields) -> filtragem_grupo (filter groups)
-> Verificacao_numero (validate phone) -> Get many tasks (ClickUp lookup)
-> id_clickup (extract task ID) -> Switch (by message type):
  |-- Text -> direct
  |-- Audio -> openAI_audio (Whisper) -> transcription
  |-- Image -> Analyze image (GPT-4O) -> OCR text
-> Merge -> Redis check (follow-up pending?) -> AI Agent1
```

## Post-processing Pipeline

```
AI Agent1 -> Structured Output Parser -> Code in JavaScript11 (extract tokens)
-> Split messages -> Loop:
  |-- Send via Z-API (with typing delay)
  |-- Log to ClickUp comments
  |-- Store in Supabase (mensagens)
-> Update metrics (agente_metricas) -> Update costs (agente_custos)
```

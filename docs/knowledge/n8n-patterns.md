# N8N Node Patterns & Versions

## LangChain Nodes Used

| Node | Type | Version | Purpose |
|---|---|---|---|
| AI Agent1 | agent | 2.2 | Main qualification agent |
| AI Agent | agent | 2.2 | Audio humanization agent |
| OpenAI Chat Model1 | lmChatOpenAi | 1.2 | GPT-5.1 for main agent |
| OpenAI Chat Model | lmChatOpenAi | 1.2 | GPT model for audio agent |
| Memória1 | memoryRedisChat | 1.5 | Redis chat memory for main agent |
| Simple Memory | memoryBufferWindow | — | Buffer memory for audio agent |
| google_calendar1 | toolWorkflow | 2.2 | Scheduling tool workflow |
| clickup_agente | toolWorkflow | 2.2 | CRM field update tool workflow |
| Think | toolThink | 1.1 | Structured reasoning |
| temperamento_comportamental | toolCode | 1.3 | Behavioral analysis via JS |
| pegar_crm | clickUpTool | — | Read CRM data |
| tag_task | clickUpTool | — | Add task tags |
| Base_eContrate | googleDocsTool | — | Knowledge base |
| resumo_lead | dataTableTool | — | Conversation summaries |
| Structured Output Parser | outputParserStructured | 1.3 | JSON schema output parsing |

## Connection Types

- `main` — Standard data flow between nodes
- `ai_tool` — Tool connections to AI Agent nodes
- `ai_languageModel` — LLM model connections
- `ai_memory` — Memory connections
- `ai_outputParser` — Output parser connections

## Error Handling Patterns

- `onError: "continueRegularOutput"` — Used on Supabase/ClickUp nodes (workflow continues on failure, but data may be lost)
- `retryOnFail: true` — Used on AI Agent1 (retries on failure)
- `alwaysOutputData: true` — Ensures downstream nodes always receive data
- Error workflow: `BpDac30P5uiuebdC` — Separate workflow for error handling

## Data Storage Patterns

- **Supabase** — Primary persistent storage (leads, messages, metrics, costs, execution logs)
- **N8N Data Tables** — Used for `estudo_lead` (conversation summaries). Note: this creates data fragmentation — consider migrating to Supabase.
- **Redis** — Fast ephemeral storage (conversation memory, behavioral profile cache, follow-up tracking, message queue, timestamp buffers)

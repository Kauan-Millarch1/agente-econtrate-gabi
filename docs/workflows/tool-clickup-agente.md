# [TOOL] Atualização CRM ClickUp

| Field | Value |
|---|---|
| **Workflow ID** | `d6j0bzfZwVJeCnMF` |
| **Name** | [ECONTRATE] Tool — Atualização CRM ClickUp |
| **Status** | ACTIVE |
| **Total Nodes** | 83 |
| **Called By** | AI Agent1 via `clickup_agente` tool |
| **Trigger** | `When Executed by Another Workflow` (toolWorkflow) |

## Purpose

Receives lead/opportunity data from the main AI Agent and saves or updates it in ClickUp CRM. Uses multiple AI sub-agents to classify and validate data before writing to custom fields.

## Input Parameters (fromAI)

| Parameter | Description | Example |
|---|---|---|
| `nome_lead` | Lead name (from parametros) | "João Silva" |
| `cargo` | Job title to hire | "Analista Financeiro" |
| `nivel` | Seniority level | "Sênior" |
| `tipo_vaga` | Contract type | "CLT", "PJ", "Remoto" |
| `estado` | Location (state/city) | "SP", "São Paulo" |
| `nome_empresa` | Company name | "Loja Star" |
| `faturamento` | Monthly revenue range | "100k-500k" |
| `pessoas_time` | Team size | "15" |
| `ramo_empresa` | Business segment | "Moda feminina" |
| `email` | Lead's email | "joao@lojastar.com" |
| `intencao` | Data type: "lead" or "vaga" | — |
| `vagas_abertas` | Number of open positions | "2" |
| `campo_indicacao` | Referral source | "Instagram" |
| `valor_salario` | Salary range | "R$ 5.000 - R$ 8.000" |
| `perfil_comportamental` | Behavioral profile | "tubarao" |
| `status_crm` | CRM status update | "qualificado" |

## Architecture

This workflow uses **6 AI sub-agents** to classify and save data:

```
execute_workflow_trigger
    ↓
    ├─ AI Agent1 (classify lead data)
    ├─ AI Agent2 (classify opportunity data)
    ├─ AI Agent3 (additional classification)
    ├─ AI Agent4 (additional classification)
    ├─ AI Agent5 (additional classification)
    └─ AI Agent6 (additional classification)
    ↓
Switch logic → ClickUp API calls per field
```

### AI Sub-Agents

| Agent | LLM | Memory | Purpose |
|---|---|---|---|
| AI Agent1 | OpenAI Chat Model3 | Simple Memory1 | Lead data classification |
| AI Agent2 | OpenAI Chat Model4 | Simple Memory2 | Opportunity data classification |
| AI Agent3 | OpenAI Chat Model6 | Simple Memory3 | Additional classification |
| AI Agent4 | OpenAI Chat Model8 | Simple Memory4 | Additional classification |
| AI Agent5 | OpenAI Chat Model1 | Simple Memory5 | Additional classification |
| AI Agent6 | OpenAI Chat Model9 | Simple Memory6 | Additional classification |

### Sentiment Analysis

| Node | LLM | Purpose |
|---|---|---|
| `Sentiment Analysis1` | OpenAI Chat Model2 | Analyze sentiment of lead data |
| `Sentiment Analysis2` | OpenAI Chat Model5 | Analyze sentiment of opportunity data |
| `Sentiment Analysis3` | OpenAI Chat Model7 | Additional sentiment |

### ClickUp Update Nodes

Individual nodes for each custom field update:

| Node | Field Updated |
|---|---|
| `ramo_empresa1` | Business segment |
| `pessoas_time1` | Team size |
| `faturamento1` | Revenue range |
| `cargo2` / `cargo3` / `cargo4` | Job title |
| `nivel2` / `nivel3` / `nivel4` | Seniority level |
| `estado1` | Location |
| `campo_indicacao1` | Referral source |
| `tipo_vaga1` / `tipo_vaga2` / `tipo_vaga3` | Contract type |
| `status_vaga` / `status_vaga1` | CRM status |
| `Create a task` / `Create a task1` | Create new ClickUp task |
| `Get a task` / `Get a task1` / `Get a task2` | Read task data |

### Data Flow Control

| Node | Type | Purpose |
|---|---|---|
| `Switch1` | switch | Route by intencao: "lead" or "vaga" |
| `Switch2` | switch | Route by status update type |
| `Split In Batches` / 1 / 2 | splitInBatches | Process fields sequentially |
| `If1` / `If2` / `If3` | if | Conditional field updates |
| `Code in JavaScript2-8` | code | Data transformation and validation |

## Node Count Summary

| Category | Count |
|---|---|
| AI Agents + LLMs + Memory | 18 |
| Sentiment Analysis | 6 |
| ClickUp operations | 18 |
| Data processing (Code, Set, Switch, If) | 18 |
| Batch processing | 6 |
| Sticky Notes | ~5 |
| Other (No Op, misc) | 12 |
| **Total** | **83** |

## Known Issues

1. **6 AI sub-agents** — High token cost per CRM update. Each agent call consumes GPT tokens even for simple field mapping. Consider replacing with deterministic code logic.
2. **3 Sentiment Analysis nodes** — Purpose unclear for CRM field updates. May be over-engineering.
3. **Duplicated field nodes** (cargo2/3/4, nivel2/3/4, tipo_vaga1/2/3) — suggests copy-paste pattern for different data paths. Hard to maintain.
4. **No error handling** — ClickUp API failures are likely silent (same pattern as main workflow).
5. **83 nodes for CRM updates** — significantly over-complex for field mapping. Could likely be reduced to 15-20 nodes with a single code node doing field routing.

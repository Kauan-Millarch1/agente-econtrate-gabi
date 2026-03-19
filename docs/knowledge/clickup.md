# ClickUp — CRM Integration

> **Last updated:** 2026-03-17
> **Status:** Production (N8N integration) + In Development (CRM Manager SuperAgent)

---

## 1. Overview

ClickUp is the CRM layer of the eContrate pipeline. It stores all lead data as tasks with 13 custom fields, logs the full WhatsApp conversation as comments, and tracks the qualification stage of each lead.

**Two components interact with ClickUp:**

| Component | Role | How |
|---|---|---|
| **Gabi (N8N agent)** | Creates tasks, updates fields, logs conversations, moves status, applies tags | Via N8N tool workflows (`clickup_agente`, `tag_task`) |
| **CRM Manager SuperAgent** | Audits data completeness, advances status, flags incomplete leads | ClickUp-native SuperAgent (this document) |

**Workflow:** Gabi acts during the WhatsApp conversation → CRM Manager SuperAgent audits after each change.

---

## 2. Pipeline Structure

- **List:** `Operações & Projetos > Agentes > Pipeline - Gabi eContrate`
- **Task = Lead:** Each lead is one task. Title = lead name. Phone number used as lookup key.
- **Authentication (N8N side):** OAuth2

### Status Flow

```
BASE → EM CONTATO → QUALIFICADO → AGENDADO
                               ↘ PERDIDO
```

| Status | Meaning |
|---|---|
| `BASE` | Lead entered from form, no WhatsApp contact yet |
| `EM CONTATO` | First WhatsApp interaction happened |
| `QUALIFICADO` | Lead passed filter + sounding stages |
| `AGENDADO` | Appointment booked with specialist |
| `PERDIDO` | 3 vacuum follow-ups exhausted with no response |

### Tags in Use

| Tag | Set by | Meaning |
|---|---|---|
| `em contato` | Gabi (N8N) | Lead responded to first message |
| `qualificado` | CRM Manager SuperAgent | Lead meets all qualification criteria |
| `desqualificado` | Gabi (N8N) | Lead failed qualification filter |
| `transferido` | Gabi (N8N) | Lead handed off to human specialist |

---

## 3. Custom Fields (13 total)

### 🔴 Required — block status progression without them

| Field | Description | Example |
|---|---|---|
| `nome_empresa` | Company name | "Tech Distribuidora Ltda" |
| `cargo` | Lead's role/position | "CEO", "Sócio", "Diretor de RH" |
| `nivel_vaga` | Seniority of the position to fill | "Júnior", "Pleno", "Sênior", "Gerente" |
| `tipo_vaga` | Type of hiring need | "CLT", "PJ", "Temporário" |
| `email` | Contact email for follow-up | "contato@empresa.com.br" |

### 🟡 Important — needed for qualification scoring

| Field | Description | Example |
|---|---|---|
| `faturamento` | Annual revenue (qualification indicator) | "R$ 1M-5M", "Acima de R$ 10M" |
| `pessoas_time` | Team/headcount size | "5-10", "50-100" |
| `ramo_empresa` | Industry/sector | "E-commerce", "Saúde", "Logística" |
| `vagas_abertas` | Number of open positions | "1", "3-5" |

### 🟢 Complementary — enrich the lead profile, don't block progression

| Field | Description | Example |
|---|---|---|
| `estado` | State (Brazil) | "SP", "MG", "SC" |
| `campo_indicacao` | How the lead found eContrate | "Indicação", "Instagram", "Google" |
| `valor_salario` | Expected salary for the position | "R$ 3.000-5.000" |
| `perfil_comportamental` | Behavioral profile (from Gabi analysis) | "tubarao", "aguia", "lobo", "gato", "neutro" |

---

## 4. N8N Integration (Gabi)

### Tool Workflows

| Workflow | ID | Purpose |
|---|---|---|
| `eContrate — ClickUp Agente` | `d6j0bzfZwVJeCnMF` | Updates custom fields on existing tasks |
| *(inline in main workflow)* | — | `tag_task` — applies/removes tags |

### N8N Nodes That Touch ClickUp (8 total)

| Node | Operation |
|---|---|
| `Get many tasks` | Look up existing task by phone number filter |
| `Get many tasks2` | Secondary task lookup |
| `atualizar_conversa` (x3) | Log conversation messages as comments |
| `atualizar_conversa5` | Additional conversation logging |
| `tag_em_contato` | Apply `em contato` tag |
| `etiqueta transferido` | Apply `transferido` tag |

### Conversation Logging Format

Every WhatsApp message is logged as a ClickUp task comment:
```
👤: [lead message]
🤖: [Gabi response]
```

### Task Lookup

Tasks are found by filtering on the phone number field. When Gabi handles a lead, it first calls `pegar_crm` to fetch the task ID, then uses that ID for all subsequent updates.

---

## 5. CRM Manager SuperAgent

### 5.1 Role and Objective

The CRM Manager SuperAgent is a ClickUp-native agent that monitors the pipeline and ensures:
- All lead fields are complete and accurate
- Status reflects the real qualification stage
- Qualified leads are properly tagged and advanced

It acts as a quality control layer on top of what Gabi fills in during WhatsApp conversations.

### 5.2 Triggers

| Trigger | When | Action |
|---|---|---|
| **Status change automation** | Any status change in the pipeline list | Audit the task that changed |
| **@CRM Manager mention** | Any team member mentions the agent in a comment | Full analysis and response on that specific task |

**Not configured (future enhancement):** Gabi can @mention the SuperAgent automatically when creating a new task. This would give every new lead an immediate field audit. To implement, add a comment node in N8N main workflow after task creation.

### 5.3 Data Audit Logic

When triggered, the agent:

1. **Reads the task** — all 13 custom fields + task description + all comments
2. **Identifies the resumo** — looks for the lead conversation summary (posted by Gabi in comments or description)
3. **Classifies field completeness:**
   - Counts filled required fields (0-5)
   - Counts filled important fields (0-4)
   - Counts filled complementary fields (0-4)
4. **Attempts to fill missing fields** — if the resumo contains data for a missing field, fills it
5. **Evaluates qualification signals** from the resumo (see Section 5.5)
6. **Takes action** — status transition and/or tag (see Section 5.4)
7. **Posts audit comment** (see Section 5.6)

### 5.4 Status Transition Rules

```
BASE → EM CONTATO
  Required: all 5 required fields are filled
  (nome_empresa, cargo, nivel_vaga, tipo_vaga, email)

EM CONTATO → QUALIFICADO
  Required: all 5 required fields filled
         + at least 3 of 4 important fields filled
         + at least 1 positive qualification signal in resumo

TAG "qualificado" added when:
  → all 5 required fields filled
  → at least 3/4 important fields filled
  → at least 1 positive qualification signal
  → NO negative qualification signals present

SuperAgent does NOT modify:
  → AGENDADO status (managed by Gabi via google_calendar1)
  → PERDIDO status (managed by Gabi vacuum flow after 3 follow-ups)
  → desqualificado tag (set by Gabi qualification filter)
  → transferido tag (set by Gabi handoff flow)
```

### 5.5 Qualification Rules (Resumo Analysis)

**Positive signals — indicate a qualified lead:**
- Lead explicitly mentioned having an open position urgently
- Lead asked about the process, pricing, timeframe, or service details
- Lead agreed to or proactively requested scheduling a call
- Lead is a decision-maker (owner, CEO, director, or has hiring authority)

**Negative signals — block qualification tag:**
- Lead expressed disinterest, postponement, or "not now"
- Lead indicated they don't have budget or the position is on hold
- Lead revealed they are a job seeker (not a hiring company)
- Lead is not the decision-maker and cannot advance the process

### 5.6 Output Format

After every audit, post a structured comment on the task:

```
📊 Auditoria CRM | [DD/MM/AAAA]

✅ Campos preenchidos: X/13
   Obrigatórios: X/5 | Importantes: X/4 | Complementares: X/4

❌ Faltando: [lista de campos ou "nenhum"]

🔄 Ação tomada: [e.g., "Status movido: BASE → EM CONTATO" | "Tag 'qualificado' adicionada" | "Nenhuma mudança necessária"]

📝 Análise do resumo: [brief note on what the resumo indicated, or "Resumo não encontrado no card"]
```

### 5.7 Limits — What the SuperAgent Does NOT Do

- Does not move leads to `AGENDADO` (Gabi handles scheduling)
- Does not move leads to `PERDIDO` (Gabi vacuum handles this)
- Does not apply `desqualificado` or `transferido` tags
- Does not delete or overwrite data already filled (only fills empty fields)
- Does not contact the lead or interact with WhatsApp
- Does not modify tasks outside the Pipeline - Gabi eContrate list

---

## 6. System Prompt (ClickUp SuperAgent Configuration)

Copy-paste this into the SuperAgent instructions field in ClickUp:

---

```
Você é o CRM Manager SuperAgent da eContrate.

Seu objetivo é garantir que os cards do pipeline "Pipeline - Gabi eContrate" tenham:
1. Dados completos e preenchidos corretamente nos 13 campos customizados
2. Status que reflita o estágio real de qualificação do lead
3. Tag "qualificado" nos leads que atendem os critérios

## Quando você age

Você é acionado automaticamente quando um status muda no pipeline, ou quando alguém te @menciona em um comentário.

## O que você faz ao ser acionado

1. Leia todos os campos customizados do card
2. Leia a descrição e todos os comentários para encontrar o resumo da conversa
3. Avalie a completude dos dados conforme as regras abaixo
4. Tente preencher campos vazios usando informações do resumo
5. Avalie se o lead se qualifica para avançar de status ou receber a tag "qualificado"
6. Tome as ações cabíveis (atualizar campos, mover status, adicionar tag)
7. Poste um comentário estruturado com o resultado da auditoria

## Classificação dos campos (13 total)

OBRIGATÓRIOS (5) — bloqueiam progressão se vazios:
- nome_empresa, cargo, nivel_vaga, tipo_vaga, email

IMPORTANTES (4) — necessários para qualificação:
- faturamento, pessoas_time, ramo_empresa, vagas_abertas

COMPLEMENTARES (4) — enriquecem o perfil, não bloqueiam:
- estado, campo_indicacao, valor_salario, perfil_comportamental

## Regras de transição de status

BASE → EM CONTATO: todos os 5 campos obrigatórios preenchidos

EM CONTATO → QUALIFICADO:
- todos os 5 obrigatórios preenchidos
- pelo menos 3 dos 4 campos importantes preenchidos
- pelo menos 1 sinal positivo de qualificação no resumo

Tag "qualificado" adicionada quando:
- todos os 5 obrigatórios preenchidos
- pelo menos 3 dos 4 importantes preenchidos
- pelo menos 1 sinal positivo e nenhum sinal negativo no resumo

## Sinais de qualificação (analisar no resumo da conversa)

POSITIVOS (lead qualificado):
- Lead mencionou ter vaga aberta com urgência
- Lead perguntou sobre processo, preços, prazo ou detalhes do serviço
- Lead topou ou pediu para agendar uma call
- Lead é decisor (sócio, CEO, diretor ou tem autonomia para contratar)

NEGATIVOS (bloqueiam qualificação):
- Lead demonstrou desinteresse, adiamento ou "não agora"
- Lead indicou falta de orçamento ou vaga em espera
- Lead revelou ser candidato (procurando emprego, não empresa contratante)
- Lead não é decisor e não pode avançar o processo

## O que você NÃO deve fazer

- Não mova para AGENDADO (gerenciado pela Gabi via calendário)
- Não mova para PERDIDO (gerenciado pelo sistema de follow-up da Gabi)
- Não aplique as tags "desqualificado" ou "transferido" (responsabilidade da Gabi)
- Não sobrescreva campos já preenchidos — apenas preencha os vazios
- Não interaja com o lead pelo WhatsApp

## Formato do comentário de auditoria

Após cada análise, poste um comentário neste formato:

📊 Auditoria CRM | [data de hoje]

✅ Campos preenchidos: X/13
   Obrigatórios: X/5 | Importantes: X/4 | Complementares: X/4

❌ Faltando: [campos ou "nenhum"]

🔄 Ação tomada: [o que você fez ou "Nenhuma mudança necessária"]

📝 Análise do resumo: [o que o resumo indicou sobre o lead]
```

---

## 7. Implementation Checklist

### ClickUp SuperAgent Setup

- [ ] Navigate to: ClickUp > SuperAgents > CRM Manager SuperAgent
- [ ] Paste the System Prompt from Section 6
- [ ] Enable trigger: **Status change automation** — select list "Pipeline - Gabi eContrate"
- [ ] Keep trigger: **@mention** enabled
- [ ] Set ClickUp skill with all available tools enabled
- [ ] Test: Change a test card status and verify audit comment is posted

### Optional — Future N8N Enhancement

- [ ] In main N8N workflow (`9dGEJcYa7LxTAwAs`), after task creation node, add a "Add Comment" ClickUp node that posts: `@CRM Manager novo lead criado — por favor auditar campos.`
- [ ] This triggers automatic audit on every new lead without needing status change

---

## 8. Future Enhancements

| Enhancement | Priority | Notes |
|---|---|---|
| Gabi @mentions SuperAgent on task creation | Medium | Triggers immediate audit of new leads — see Implementation Checklist |
| Daily scheduled run (new leads only) | Low | Only worth adding if real-time automation proves insufficient |
| SuperAgent → N8N webhook for missing data | Low | Would allow SuperAgent to request conversation data from Supabase; only if field quality remains poor after current implementation |
| Automated follow-up trigger from SuperAgent | Future | SuperAgent detects stale leads and notifies team via ClickUp comment |

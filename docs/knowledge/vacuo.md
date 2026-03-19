# Método Vácuo v2.0 — Documentação

## O que é

O Método Vácuo é um sistema de follow-up automático para leads que entram em silêncio após interação com o agente Gabi. Quando um lead para de responder sem que a conversa tenha sido encerrada formalmente, o método detecta esse "vácuo" e inicia uma sequência de tentativas de reengajamento com escalação progressiva de tempo.

**Objetivo:** recuperar leads que potencialmente têm interesse mas pararam de responder por distração, hesitação ou esquecimento — antes que sejam descartados.

**Versão atual:** v2.0 (Supabase-backed, stateful entre Wait nodes)

---

## Como Funciona — Fluxo Completo

```
[Mensagem do lead chega]
          │
          ▼
    cancelar_vacuo ──────────────────────────────────────────────────────┐
    (atualiza status='cancelado' se existir registro ativo)              │
          │                                                               │
          ▼                                                               │
  [Fluxo principal do agente Gabi]                                       │
  (qualificação, respostas, CRM, etc.)                                   │
          │                                                               │
          ▼                                                               │
  Classificador GPT-4.1-mini                                             │
  Input: msg_lead + resposta_agente + intencao + status_crm              │
  Output: "vacuo" ou "encerrar"                                          │
          │                                                               │
    ┌─────┴──────┐                                                        │
    │            │                                                        │
  encerrar     vacuo                                                      │
    │            │                                                        │
   fim           ▼                                                        │
          buscar_vacuo (Supabase SELECT por telefone)                     │
                │                                                         │
        ┌───────┴────────┐                                                │
        │                │                                                │
   não existe         existe                                              │
        │                │                                                │
   criar_vacuo    resetar_vacuo                                           │
   (tentativa=0)  (tentativa=0, status='ativo')                          │
        │                │                                                │
        └───────┬─────────┘                                               │
                │                                                         │
                ▼                                                         │
        espera_vacuo_1 (15 minutos)                                       │
                │                                                         │
                ▼                                                         │
           ler_vacuo (Supabase SELECT)                                    │
                │                                                         │
        ┌───────┴────────┐                                                │
        │                │                                                │
  status='cancelado'  status='ativo'  ◄──── Lead respondeu ─────────────┘
        │                │
  vacuo_cancelado   verificar_limite
       (fim)        (tentativa < 3?)
                         │
                   ┌─────┴──────┐
                   │            │
               esgotado     dentro do limite
                   │            │
           marcar_esgotado  enviar_followup
                   │        (Z-API WhatsApp)
           ┌───────┴       incrementar_vacuo
           │               tempo_por_tentativa
    reatimar_perdido              │
    reativar_para_sdr    ┌────────┼────────┐
    (Supabase + CRM)     │        │        │
                      tent=1   tent=2   tent=3
                      1 hora   24h     esgotado
                         │        │
                    espera_vacuo_2  espera_vacuo_3
                         │        │
                         └────────┘
                              │
                         ler_vacuo (loop)
```

---

## Classificador

O classificador é um LLM separado que decide se o lead deve entrar em vácuo ou se a conversa deve ser encerrada.

| Campo | Valor |
|---|---|
| **Modelo** | GPT-4.1-mini (Message a Model node) |
| **Node N8N** | Não nomeado explicitamente — roteado por `Switch5` |
| **Output possível** | `"vacuo"` ou `"encerrar"` |

**Prompt do classificador (contexto passado):**
```
Mensagem do lead: "{msg_lead}"
Resposta do agente: "{resposta_agente}"
Intenção detectada: {intencao_detectada}
Status CRM: {status_crm}

Analise a troca acima e responda APENAS:
"encerrar" ou "vacuo"
```

**Lógica esperada:**
- `"vacuo"` → lead não respondeu de forma conclusiva, ainda há chance de conversão
- `"encerrar"` → lead explicitamente encerrou, desqualificou, ou não faz sentido fazer follow-up

---

## Schema da Tabela `vacuo` (Supabase)

| Coluna | Tipo | Default | Propósito |
|---|---|---|---|
| `telefone` | TEXT | — | Chave primária — número do lead |
| `register_id` | TEXT | — | ID da última mensagem enviada pelo agente |
| `tentativa` | INTEGER | 0 | Contador de tentativas de follow-up (0–3) |
| `nome_lead` | TEXT | — | Nome do lead para mensagens personalizadas |
| `clickup_task_id` | TEXT | — | ID da task no ClickUp para atualizações de CRM |
| `status` | TEXT | `'ativo'` | Estado atual: `ativo` / `cancelado` / `esgotado` |
| `created_at` | TIMESTAMPTZ | now() | Timestamp de criação do registro |
| `updated_at` | TIMESTAMPTZ | now() | Timestamp da última atualização |

**Estados do `status`:**
- `ativo` — vácuo em andamento, aguardando resposta do lead
- `cancelado` — lead respondeu, follow-up interrompido
- `esgotado` — 3 tentativas realizadas sem resposta, lead marcado como PERDIDO

---

## Nodes N8N — Descrição Detalhada

### `cancelar_vacuo`
- **Tipo:** Supabase UPDATE
- **Quando executa:** No início de todo fluxo de entrada (antes do agente)
- **O que faz:** Atualiza `status = 'cancelado'` e `updated_at = now()` para o telefone do lead
- **Por que é o primeiro node:** Garante que se o lead responder durante uma janela de espera, o follow-up seja cancelado antes de qualquer processamento adicional
- **Impacto se falhar:** Lead pode receber follow-up mesmo após responder (silent failure — `onError=continueRegularOutput`)

### `buscar_vacuo`
- **Tipo:** Supabase SELECT
- **Input:** `telefone` do lead (vindo de `Switch5`)
- **Output:** Registro da tabela `vacuo` ou vazio

### `vacuo_existe`
- **Tipo:** IF condicional
- **Condição:** Verifica se `buscar_vacuo` retornou algum registro
- **Rota SIM:** `resetar_vacuo`
- **Rota NÃO:** `criar_vacuo`

### `resetar_vacuo`
- **Tipo:** Supabase UPDATE
- **Quando usa:** Lead já estava em vácuo anteriormente e voltou a entrar em vácuo
- **O que faz:** Reseta `tentativa = 0`, `status = 'ativo'`, `updated_at = now()`
- **Por que importa:** Evita que o lead salte etapas de escalação por ter um registro antigo

### `criar_vacuo`
- **Tipo:** Supabase INSERT
- **O que faz:** Cria novo registro com `tentativa=0`, `status='ativo'`, dados do lead

### `espera_vacuo_1`
- **Tipo:** Wait node
- **Duração:** 15 minutos
- **Quando executa:** Após `resetar_vacuo` ou `criar_vacuo`

### `espera_vacuo_2`
- **Tipo:** Wait node
- **Duração:** 1 hora
- **Quando executa:** Após `incrementar_vacuo` com `tentativa = 1`

### `espera_vacuo_3`
- **Tipo:** Wait node
- **Duração:** 24 horas
- **Quando executa:** Após `incrementar_vacuo` com `tentativa = 2`

### `ler_vacuo`
- **Tipo:** Supabase SELECT
- **Quando executa:** Após cada Wait node
- **O que faz:** Lê o estado atual do registro para verificar se ainda está ativo
- **Por que é necessário:** O Wait node "hiberna" a execução; o estado pode ter mudado durante a espera

### `vacuo_ainda_ativo`
- **Tipo:** IF condicional
- **Condição:** `status == 'ativo'`
- **Rota SIM:** `verificar_limite`
- **Rota NÃO:** `vacuo_cancelado`

### `vacuo_cancelado`
- **Tipo:** Node terminal (No-op)
- **Quando executa:** Quando o lead respondeu durante a janela de espera
- **O que faz:** Apenas encerra o fluxo de vácuo sem ação adicional

### `verificar_limite`
- **Tipo:** IF condicional
- **Condição:** `tentativa < 3`
- **Rota dentro do limite:** `enviar_followup`
- **Rota esgotado:** `marcar_esgotado`

### `enviar_followup`
- **Tipo:** HTTP Request (Z-API)
- **O que faz:** Envia mensagem de follow-up via WhatsApp para o lead
- **Personalização:** Usa `nome_lead` da tabela vácuo

### `incrementar_vacuo`
- **Tipo:** Supabase UPDATE
- **O que faz:** Incrementa `tentativa + 1`, atualiza `updated_at`

### `tempo_por_tentativa`
- **Tipo:** Switch
- **Condição:** Valor de `tentativa` após incremento
- **Rota tentativa=1:** `espera_vacuo_2` (1 hora)
- **Rota tentativa=2:** `espera_vacuo_3` (24 horas)
- **Rota tentativa=3:** `marcar_esgotado`

### `marcar_esgotado`
- **Tipo:** Supabase UPDATE
- **O que faz:** Atualiza `status = 'esgotado'` no registro de vácuo

### `reatimar_perdido`
- **Tipo:** Supabase UPDATE
- **O que faz:** Atualiza status do lead para `PERDIDO` na tabela `Leads`

### `reativar_para_sdr`
- **Tipo:** ClickUp UPDATE (presumível)
- **O que faz:** Atualiza a task no ClickUp marcando o lead como perdido no CRM

---

## Escalação Progressiva

| Tentativa | Espera antes do envio | Node de espera |
|---|---|---|
| 0 (primeiro follow-up) | 15 minutos | `espera_vacuo_1` |
| 1 (segundo follow-up) | 1 hora | `espera_vacuo_2` |
| 2 (terceiro follow-up) | 24 horas | `espera_vacuo_3` |
| 3 (limite atingido) | — | `marcar_esgotado` |

**Raciocínio da escalação:**
- 15 min: lead pode ter se distraído momentaneamente
- 1h: lead pode estar em reunião ou ocupado
- 24h: último recurso antes de descarte — lead teve tempo suficiente para responder

---

## Cancelamento Automático

O cancelamento automático é o mecanismo central de segurança do método. Funciona assim:

1. `cancelar_vacuo` é conectado diretamente a `parametros` (entry point do fluxo)
2. **Toda mensagem recebida** — independente do conteúdo — dispara o `cancelar_vacuo`
3. Se existir um registro `ativo` para o telefone, ele é marcado como `cancelado`
4. Quando o Wait node acorda e `ler_vacuo` é executado, o `status='cancelado'` redireciona para `vacuo_cancelado` (fim)
5. O follow-up agendado **nunca é enviado** após a resposta do lead

**Race condition:** Existe uma janela mínima entre o lead responder e o follow-up ser enviado (se ocorrerem simultaneamente). O N8N processa execuções de forma assíncrona, então em casos extremos o follow-up pode ser enviado antes do cancelamento ser processado. Na prática, isso é raro.

---

## Desfechos Possíveis

| Situação | `status` na tabela | Status do lead | Ação no CRM |
|---|---|---|---|
| Lead responde durante vácuo | `cancelado` | Continua no fluxo normal | Sem alteração |
| Classificador retorna `"encerrar"` | Registro não criado | Sem alteração | Sem alteração |
| Lead não responde (3 tentativas) | `esgotado` | `PERDIDO` | Task atualizada no ClickUp |
| Lead entra em vácuo novamente após responder | `ativo` (resetado) | Sem alteração | Sem alteração |

---

## Integração com o Fluxo Principal

```
workflow.json
│
├── parametros (entry point)
│   └── cancelar_vacuo ─────────────────────────────────────────┐
│                                                                 │ (cancela vácuo ativo)
├── [fluxo de qualificação completo]                             │
│                                                                 │
└── Switch5 (classificador pós-agente)                          │
    ├── "encerrar" → fim                                         │
    └── "vacuo" → buscar_vacuo → ... → espera → ler_vacuo ──────┘
```

O vácuo é um fluxo **paralelo e assíncrono** ao fluxo principal — não bloqueia nem interfere na qualificação em andamento.

---

## Pontos de Atenção

### Wait nodes e disponibilidade da instância
Os Wait nodes do N8N pausam a execução e retomam após o tempo configurado. Se a instância N8N reiniciar durante uma janela de espera, execuções pendentes podem ser perdidas. Isso significa que leads em vácuo podem não receber o follow-up planejado se houver downtime.

**Mitigação:** Monitorar a tabela `vacuo` para registros com `status='ativo'` e `updated_at` antigo — podem indicar execuções perdidas.

### Falhas silenciosas
`cancelar_vacuo` usa `onError=continueRegularOutput`. Se a operação falhar (ex: Supabase indisponível), o vácuo **não é cancelado** e o lead pode receber follow-up mesmo após responder.

### Contagem de tentativas
- `tentativa` começa em `0` (criação)
- Após primeiro envio: `tentativa = 1`
- Após segundo envio: `tentativa = 2`
- Após terceiro envio: `tentativa = 3` → esgotado
- Total de follow-ups enviados: **3 mensagens**

### Sem personalização por tentativa
Atualmente todas as tentativas enviam a mesma mensagem via `enviar_followup`. Uma melhoria seria variar o conteúdo/tom por tentativa (mais urgente na última, por exemplo).

### Lead que responde "errado"
Se o lead responder algo que o classificador interpreta como `"vacuo"` novamente (ex: mensagem ambígua), um novo ciclo de vácuo é iniciado com `tentativa` resetado. Isso pode gerar loops se o lead envia mensagens que sempre são classificadas como vácuo.

---

## Correção Implementada — Guarda Final (v2.1)

**Problema corrigido:** Follow-up sendo enviado mesmo após o lead responder, devido a falha silenciosa no `cancelar_vacuo` (`onError=continueRegularOutput`).

**Diagnóstico do incidente (Kauan, 12/03/2026):**
```
~14:05  Vácuo criado (espera_vacuo_1 = 15min inicia)
14:17   Lead responde → cancelar_vacuo executa → FALHA SILENCIOSA (Supabase timeout)
14:18   Lead responde novamente → cancelar_vacuo falha novamente
14:20   espera_vacuo_1 expira → ler_vacuo lê status='ativo' → follow-up enviado ❌
```

**Solução aplicada:** Adicionada segunda verificação do status imediatamente antes do envio.

**Fluxo atualizado (após escolher_mensagem):**
```
escolher_mensagem
      ↓
verificar_status_final   (Supabase GET — relê status atual da tabela vacuo)
      ↓
status_ainda_ativo       (IF: status === 'ativo'?)
      ├── SIM → enviar_followup     (único caminho que envia mensagem)
      └── NÃO → followup_abortado   (encerra sem enviar)
```

Mesmo que `cancelar_vacuo` falhe na entrada do lead, quando o Wait node expira o agente terá processado as mensagens do lead (re-tentando o cancelamento). A guarda final detecta esse estado e aborta o envio.

---

## Oportunidades de Melhoria

| Item | Prioridade | Descrição |
|---|---|---|
| Mensagens por tentativa | P2 | Variar conteúdo/tom do follow-up em cada tentativa |
| Métricas de vácuo | P2 | Rastrear taxa de conversão pós-vácuo vs. leads encerrados |
| Alerta de execuções perdidas | P1 | Detectar registros `ativo` com `updated_at` excessivamente antigo |
| Horário de envio | P2 | Não enviar follow-ups fora do horário comercial (atualmente ignora horário) |
| A/B test de timing | Backlog | Testar diferentes janelas de espera (ex: 30min, 2h, 48h) |

---

## Referências

- Implementação: `workflow.json` — nodes `cancelar_vacuo`, `buscar_vacuo`, `vacuo_existe`, `resetar_vacuo`, `criar_vacuo`, `espera_vacuo_1/2/3`, `ler_vacuo`, `vacuo_ainda_ativo`, `vacuo_cancelado`, `verificar_limite`, `enviar_followup`, `incrementar_vacuo`, `tempo_por_tentativa`, `marcar_esgotado`, `reatimar_perdido`, `reativar_para_sdr`
- Schema resumido: `docs/knowledge/CLAUDE.md` — seção "vacuo table"
- Fluxo principal: `docs/knowledge/CLAUDE.md` — seção "Core Message Flow" item 11
- Melhorias relacionadas: `docs/improvements.md`

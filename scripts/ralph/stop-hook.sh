#!/usr/bin/env bash
# ralph/stop-hook.sh
# Stop hook para Claude Code — implementa o ralph loop.
# Chamado pelo Claude Code toda vez que Claude tenta encerrar a sessão.
#
# Exit codes:
#   0 = permite parar (sem sessão ativa, conclusão detectada, ou max iter atingido)
#   2 = bloqueia a parada + imprime próximo prompt no stdout (Claude continua)

set -euo pipefail

PROJECT_ROOT="c:/Users/kauan.millarch_ecomm/Desktop/Projects/N8n Workflows/Agente eContrate Gabi 1.0"
RALPH_DIR="$PROJECT_ROOT/scripts/ralph"
STATE_FILE="$RALPH_DIR/state.json"
LOG_FILE="$RALPH_DIR/review-log.md"
MAX_ITERATIONS="${RALPH_MAX_ITER:-5}"
COMPLETION_MARKER="RALPH_LOOP_COMPLETE"

# Consome stdin (obrigatório — Claude Code envia JSON pela stdin; ignorar trava o processo)
cat > /dev/null

# Sem sessão ativa → permite parar normalmente
if [ ! -f "$STATE_FILE" ]; then
  exit 0
fi

# Lê iteração atual do state.json
CURRENT_ITER=$(python3 -c "
import json, sys
try:
    d = json.load(open('$STATE_FILE'))
    print(d.get('iteration', 0))
except Exception as e:
    print(0, file=sys.stderr)
    print(0)
")

# Completion marker encontrado no log → para e limpa
if [ -f "$LOG_FILE" ] && grep -q "$COMPLETION_MARKER" "$LOG_FILE" 2>/dev/null; then
  echo "[ralph] Marker de conclusão encontrado após $CURRENT_ITER iteração(ões). Loop encerrado." >&2
  rm -f "$STATE_FILE"
  exit 0
fi

# Max iterações atingido → para com aviso no log
if [ "$CURRENT_ITER" -ge "$MAX_ITERATIONS" ]; then
  echo "[ralph] Limite de $MAX_ITERATIONS iterações atingido. Loop encerrado." >&2
  python3 -c "
import datetime
with open('$LOG_FILE', 'a', encoding='utf-8') as f:
    f.write('\n---\n')
    f.write('**[RALPH] Limite de $MAX_ITERATIONS iterações atingido — loop encerrado automaticamente.**\n')
    f.write(f'**Timestamp:** {datetime.datetime.now().strftime(\"%Y-%m-%d %H:%M:%S\")}\n')
" 2>/dev/null || true
  rm -f "$STATE_FILE"
  exit 0
fi

# Incrementa contador de iterações
NEXT_ITER=$((CURRENT_ITER + 1))
python3 -c "
import json
d = json.load(open('$STATE_FILE'))
d['iteration'] = $NEXT_ITER
json.dump(d, open('$STATE_FILE', 'w'), indent=2)
" 2>/dev/null

echo "[ralph] Iteração $CURRENT_ITER concluída. Iniciando iteração $NEXT_ITER de $MAX_ITERATIONS..." >&2

# Reinjecta o prompt → Claude Code captura este stdout como nova mensagem do usuário
cat << 'RALPH_PROMPT'
[RALPH LOOP — Iteração de Revisão]

Você está em modo de revisão iterativa do projeto "Agente eContrate Gabi 1.0".

**Tarefa desta iteração:**

1. Leia os seguintes arquivos para contexto atualizado:
   - docs/improvements.md (backlog priorizado P0/P1/P2)
   - docs/roadmap.md (iniciativas estratégicas)
   - docs/knowledge/CLAUDE.md (visão geral do projeto)
   - Demais arquivos em docs/knowledge/ que ainda não revisou

2. Use o MCP tool `mcp__claude_ai_n8n__get_workflow_details` (workflow ID: `9dGEJcYa7LxTAwAs`) e inspecione:
   - Nodes com `onError` não configurado (especialmente Supabase e ClickUp)
   - Inconsistências entre a documentação e o workflow real (nodes referenciados nos docs mas ausentes, ou vice-versa)
   - Naming convention violations (nodes em inglês que deveriam seguir snake_case português)
   - Nodes críticos sem `retryOnFail` (ex: chamadas à API externa)
   - Gaps no tratamento de erros do fluxo principal

3. Compare o estado atual com improvements.md:
   - Quais itens P0/P1 ainda estão pendentes?
   - Há novos problemas encontrados no passo 2 que não estão documentados?
   - Há itens marcados como "DONE" que precisam ser revisados?

4. Escreva seus findings em `scripts/ralph/review-log.md`, **anexando** ao conteúdo existente (não substitua):
   ```markdown
   ## Iteração N — YYYY-MM-DD HH:MM
   ### Problemas Encontrados
   - [P0/P1/P2] Descrição do problema + node/arquivo afetado
   ### Oportunidades Identificadas
   - Descrição da oportunidade
   ### Ações Recomendadas
   - Ação específica com node/arquivo alvo
   ```

5. **Critério de conclusão:** Se você não encontrou nenhum problema novo (já documentado ou trivial), ou se cobriu todas as áreas relevantes, escreva em uma linha isolada no log:
   ```
   RALPH_LOOP_COMPLETE
   ```
   Seguido de um resumo final do que foi coberto.

**IMPORTANTE:** Não implemente mudanças. Apenas analise e documente findings. Qualquer alteração requer aprovação explícita do usuário.
RALPH_PROMPT

exit 2

# ORCHESTRATION.md

Estado vivo da orquestração do MedidoR. Atualizar ao fim de cada sprint.

## Estado atual
- Branch: `add_new_feat` (worktree `shiny-engine`)
- Base publicada: `4b766c2` (orquestração e bloqueio de novo zoom até RESET)
- Sprint atual: traços e marcadores 10% maiores, rolagem Dataframe do Calib
  e regressões de interação e de planilhas.
- Validação visual aprovada. Commit e push em `add_new_feat` autorizados.

## Decisões
- Formato legado de calibração é convertido na leitura, sem sobrescrever a
  origem; o save grava o schema atual.
- Planilhas de medição não são convertidas (schemas compatíveis desde v1.2.0).
- Vista ampliada: novos brushes são ignorados depois de um zoom; `RESET`
  restaura a imagem inteira e reativa o zoom.
- As abas Dataframe usam as mesmas opções de tabela. O Calib renderiza os
  dados normalizados em memória e atualiza a tabela após gravar a planilha.
- O push em `add_new_feat` fica condicionado à validação e à solicitação
  explícita do usuário. Não alterar `main`.
- Configuração de orquestração fica somente no projeto, versionada.

## Contrato de handoff (subagentes)
```
Entrada:  arquivos exatos + restrições + convenções
Saída:    ≤10 linhas (o que mudou, validações, pendências reais)
Parada:   critério de conclusão explícito ou bloqueio declarado
```

## Checkpoint (retomada após compressão/queda)
1. Ler este arquivo e `AGENTS.md`.
2. Conferir `git status` / `git log -3`.
3. Continuar do sprint atual, sem re-varrer o repositório.

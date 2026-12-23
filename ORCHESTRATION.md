# ORCHESTRATION.md

Estado vivo da orquestração do MedidoR. Atualizar ao fim de cada sprint.

## Estado atual
- Branch: `add_new_feat` (worktree `shiny-engine`)
- Base: `a5a35f1` (compatibilidade de planilhas legadas)
- Sprint atual: ambiente de orquestração + bloqueio de novo zoom na vista ampliada
- Status: implementado e validado (suíte completa + `R CMD check` 0/0/0)
- Pendências: nenhuma

## Decisões
- Formato legado de calibração é convertido na leitura, sem sobrescrever a
  origem; o save grava o schema atual.
- Planilhas de medição não são convertidas (schemas compatíveis desde v1.2.0).
- Vista ampliada: novos brushes são ignorados depois de um zoom; `RESET`
  restaura a imagem inteira e reativa o zoom.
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

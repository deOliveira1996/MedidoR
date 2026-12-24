# ORCHESTRATION.md

Estado vivo da orquestração do MedidoR. Atualizar ao fim de cada sprint.

## Estado atual
- Branch: `add_new_feat` (worktree `shiny-engine`)
- Base publicada: `7a30668` (traços e marcadores 10% maiores e rolagem do Calib)
- Sprint atual: contraste dos seletores de tabela e de diretório nos dois apps,
  e padronização das instruções do Calib com o MedidoR.
- Status local: 426 verificações direcionadas passaram nos dois apps; um aviso
  de ambiente (Shiny compilado em versão mais nova do R). Capturas antes/depois
  produzidas e visual aprovado pelo usuário. Após a interrupção causada pelo
  reinício do servidor, `R CMD check` concluído: 0 erros, 0 warnings e 0 notes,
  incluindo testes e reconstrução das vinhetas. Integridade dos arquivos visuais,
  de testes e das fixtures conferida por SHA-256.
- Commit e push em `add_new_feat` autorizados pelo usuário após aprovação do
  `R CMD check`. Não alterar `main`.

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

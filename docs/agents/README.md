# Matriz de orquestração de agentes

Referência para escolher skill, subagente e gate de validação em cada tipo de
tarefa. Complementa `AGENTS.md` e `ORCHESTRATION.md`.

| Tarefa | Skill | Subagente | Gate |
|---|---|---|---|
| App Shiny (UI, zoom, brush, clique) | `medidor-shiny-conventions` + `r-shiny-app-engineering` | `explorer` (recon) → `fixer` (edição) | testes direcionados + suíte |
| Pacote R (DESCRIPTION, NAMESPACE, roxygen) | `r-package-architect` | `fixer` | `R CMD check` |
| Antes de implementar | `verification-planning` | orquestrador | plano de verificação |
| Patches acumulados / solução crescendo | `step-back` | `oracle` | decisão de simplificação |
| Git, branch, PR, release | `github-workflow-standard` | orquestrador | `git diff --check` + commit |
| Logs, docstrings, commits | `local-routing` | `local-triage` / `local-summarizer` | revisão do orquestrador |
| Exploração ampla de código | `codemap` | `explore` | mapa revisado |
| Escrita científica / auditoria | `scientific-writing-audit` | `general` | revisão por pares |
| Workspaces isolados | `worktrees` | `general` | comandos no workdir correto |
| Sessão longa / contexto grande | `token-context-optimizer` + `agent-orchestration-protocol` | orquestrador | compress em milestones |

## Regras
1. O orquestrador mantém o estado e decide; subagentes executam escopo fechado.
2. Uma lane por arquivo: evitar que dois subagentes editem o mesmo arquivo.
3. Todo handoff volta em ≤10 linhas com validações e pendências.
4. Gates na ordem: testes direcionados → suíte completa → `R CMD check` →
   `git diff --check`.
5. Sem polling; aguardar `<background-result>`.

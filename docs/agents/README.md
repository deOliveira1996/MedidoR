# Matriz de orquestração de agentes

Referência para escolher skill, subagente e gate de validação em cada tipo de
tarefa. Complementa `AGENTS.md` e `ORCHESTRATION.md`.

| Tarefa | Skill | Subagente | Gate |
|---|---|---|---|
| App Shiny (zoom, brush, clique) | `r-shiny-app-engineering` + `verification-planning` | `explorer` (investigação) → `fixer` (edição delimitada) | gestos reais no navegador quando relevantes + testes direcionados |
| Layout e ajustes visuais | `r-shiny-app-engineering` | `designer` | comparação visual nas mesmas condições; verificar layout no navegador |
| Pacote R (DESCRIPTION, NAMESPACE, roxygen) | `r-package-architect` | `fixer` | `R CMD check` |
| Antes de implementar | `verification-planning` | orquestrador | plano de verificação |
| Decisão arquitetural ou impasse de alto risco | `orchestration` | `oracle` | decisão fundamentada e critério de verificação |
| Git, branch, PR, release | `github-workflow-standard` | orquestrador | `git diff --check` + commit |
| Logs, docstrings, triagem | `token-economy` + `local-model-orchestration` | `local-triage` / `local-summarizer` | revisão do orquestrador |
| Exploração ampla de código | `token-economy` | `explore` | mapa revisado |
| Escrita científica / auditoria | `scientific-writing-audit` | orquestrador | revisão por pares |
| Workspaces isolados | `worktrees` | orquestrador | comandos no workdir correto |
| Sessão longa / contexto grande | `token-economy` + `orchestration` | orquestrador | compactação em marcos concluídos |

## Regras
1. O orquestrador mantém o estado e decide; subagentes executam escopo fechado.
2. Uma lane por arquivo: evitar que dois subagentes editem o mesmo arquivo.
3. Todo handoff volta em ≤10 linhas com validações e pendências.
4. Gates na ordem: testes direcionados → suíte completa → `R CMD check` →
   `git diff --check`.
5. Sem polling; aguardar `<background-result>`.
6. Confirme o inventário da sessão antes de acionar skills ou agentes: esta
   matriz orienta a delegação, mas não registra recursos no ambiente.

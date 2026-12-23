# AGENTS.md

Regras para agentes que trabalham no repositório MedidoR.

## Visão geral
Pacote R com dois apps Shiny (`inst/shiny-apps/MedidoR` e `inst/shiny-apps/Calib`)
para medição de imagens (morfometria, distâncias e calibração de escala).

## Estrutura
- `R/` — funções internas do pacote (`helpers.R`, `calib.R`, `modals.R`,
  `update_measurements.R`, `paths.R`, ...).
- `inst/shiny-apps/<App>/` — `ui.R`, `server.R`, `viewer.js`, `photogrammetry.css`.
- `tests/testthat/` — testes herméticos (`helper-apps.R` concentra os helpers).
- `inst/extdata/` — fixtures fixas; **nunca modificar**.

## Comandos
```r
devtools::load_all(quiet = TRUE)
testthat::test_local()
devtools::check(manual = FALSE, error_on = "warning")   # 0 erros/warnings/notes
```
Antes de commitar: `git diff --check`.

## Contratos protegidos
- Exports: `calib_GUI()`, `medidor_GUI()`, `dtfilter()`.
- Internals usados pelos apps: `pairwise_distances`, `polyline_length`,
  `show_measurement_modal`, `build_morpho_entry`, `get_directory_path`,
  `get_file_paths`, `update_measurements`, `calib`.
- Schemas xlsx e nomes de colunas (`BL`, `WD_*`, `imid`, `ImageID`).
- Fórmulas: `C_Alt = F_Alt + TO_Alt`, `eGSD = round(OBJ_L / OBJ_P, 4)`,
  `LcGSD = cGSD * OBJ_P`, `EstLength = cGSD * Pixel`, Body Length = soma das
  distâncias ponto a ponto.
- Fixtures de `inst/extdata` (algumas são intencionalmente legadas).

## Convenções
- Estado dos apps em `rv <- shiny::reactiveValues(...)`; guards com `req()`.
- `setwd()` apenas no handler `confirmBtn`; o diretório do usuário fica em
  `rv$user_dir`.
- Imagens sempre carregadas/transformadas em memória; nunca sobrescrever o
  arquivo de origem.
- Sem dependências novas em `DESCRIPTION` sem justificativa explícita.
- Compatibilidade Windows/Linux/macOS: usar `file.path()`, evitar caminhos fixos.
- Evitar arredondar valores calculados antes da gravação; formatação é só de
  exibição.

## Branch e git
- Trabalhar em `add_new_feat` ou branch de feature; nunca merge/push em `main`
  sem pedido explícito do usuário.
- Commits seguem Conventional Commits (`fix:`, `feat:`, `test:`, `docs:`).
- Este repositório é usado via git worktree; o `.git` principal fica no
  worktree de origem.

## Subagentes
- Delegar só quando houver ganho claro de isolamento/paralelismo.
- Tarefa com escopo fechado: arquivos de entrada/saída, restrições, formato de
  retorno.
- Handoff de retorno em no máximo 10 linhas (o que mudou, validações, pendências).
- Nunca fazer polling ou `sleep`; o resultado chega como `<background-result>`.

## Gestão de contexto
- Fazer compress em milestones concluídos.
- Preferir `ctx_search` e leituras direcionadas a reler logs inteiros.
- Nunca colar saídas brutas extensas no contexto; resumir.

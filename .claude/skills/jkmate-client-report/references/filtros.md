# Filtro de trabajo interno

Qué queda afuera de los informes al cliente porque no le aporta. Se amplía con el paso 6. Ante un caso
dudoso, preguntá al desarrollador.

## Se excluye

| Qué | Cómo se reconoce |
|---|---|
| Tooling del repo | Cambios en `.claude/` (skills, hooks, scripts como `registrar-aplicado.ps1`) |
| Convenciones internas | Commits "Convenciones: ...", cambios en `docs/convenciones/` |
| Tests automatizados | Playwright, smoke tests (por ejemplo, la tarea 6833) |
| Herramientas del catálogo | `JKMT_DONDE_SE_USA` y similares |
| Changes de otros clientes | El `proposal.md` o el ticket nombran a otro cliente |
| Correcciones de la propia propuesta | Commits que solo corrigen artefactos ("quitar rollbacks renombrados", "corregir título") |

## Se incluye aunque parezca interno

| Qué | Por qué |
|---|---|
| Herramientas temporales `TMP_` usadas para corregir datos del cliente | Son parte del esfuerzo del período: van como trabajo de análisis, sin nombrarlas en el gerencial |
| Exploraciones y consultas al cliente | Son decisiones tomadas o pendientes del cliente |

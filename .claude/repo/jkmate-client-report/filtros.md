# Filtros propios de jk3-low-code

Se suman a `references/filtros.md` del plugin. Las exclusiones propias de un cliente van en su
`preferencias.md`.

## Se excluye

| Qué | Cómo se reconoce |
|---|---|
| Tooling del repo | Scripts como `registrar-aplicado.ps1`, carpeta `tools/`, skills de VCS de formularios (`*-skills-vcs-*`), identificación del desarrollador en tickets-jkmate-mcp (tarea 6901) |
| Tests automatizados | Playwright (`playwright/`, tarea 6902), smoke tests (por ejemplo, la tarea 6833) |
| Herramientas del catálogo | `JKMT_DONDE_SE_USA` y similares |
| Convenciones internas | Cambios en `docs/convenciones/` |

## Se incluye aunque parezca interno

| Qué | Por qué | Cómo |
|---|---|---|
| Herramientas temporales `TMP_` (y `FIX_`, respaldos `*_BKP`) usadas para corregir datos del cliente | Son parte del esfuerzo del período y quedan en producción hasta que se borran | En el gerencial, como trabajo de análisis, sin nombrarlas. En el informe de IT, sección **"Objetos temporales en producción"**: tabla `Objeto | Ítem | Se borra` (cuándo y con qué condición) |
| Limpieza de objetos temporales prevista (por ejemplo, un change `*-limpieza-*`) | IT tiene que saber qué se borra y cuándo | En IT, dentro de "Objetos temporales en producción"; en el gerencial, como próximo paso con su fecha estimada |

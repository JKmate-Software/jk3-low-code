# dashboardDocumentacionProcesos/stats-consulta-documentacion-universo-total Specification

## Purpose

Define cómo se calculan las 4 stat cards de la vista "Consultar documentación" cuando se alimentan de
datos reales, asegurando que su denominador sea el universo de procesos `JKMTWEB3=1` del sistema y no
solo los que ya tienen un artículo de documentación asociado.

> Nota: al momento de este change, `GRID_CONSULTAR_DOC_PROC`/`PROC_GET_DOC_PROCESOS_DASHD` (la grilla
> hermana de esta vista) todavía NO filtra por `JKMTWEB3` y sigue listando el total sin filtrar
> (5058 filas). Igualar ese filtro en la grilla queda fuera de alcance de este change y se resuelve en
> una tarea aparte -- mientras tanto el denominador de las stat cards (2090, `JKMTWEB3=1`) no va a
> coincidir con el total de filas que se ve en la grilla debajo.

## Requirements

### Requirement: Denominador de las stat cards sobre el universo de procesos JKMTWEB3=1
`PROC_GET_STATS_CONSULTA_DASHD` SHALL calcular el campo `TOTAL_PROCESOS_SISTEMA` como la cantidad
de filas de `PROCESOS_SISTEMAS` con `JKMTWEB3=1`, no como `COUNT(DISTINCT COD_PROCESO_SISTEMA)` sobre
`ARTICULOS_HELPDESK` ni como el total sin filtrar de `PROCESOS_SISTEMAS`.

#### Scenario: Denominador coincide con el total de procesos JKMTWEB3=1
- **WHEN** se invoca `PROC_GET_STATS_CONSULTA_DASHD`
- **THEN** `TOTAL_PROCESOS_SISTEMA` SHALL ser igual a
  `SELECT COUNT(*) FROM PROCESOS_SISTEMAS WHERE JKMTWEB3=1`

### Requirement: Guía de usuario publicada sobre el universo JKMTWEB3=1
`GUIA_USUARIO_PUB` y `PCT_GUIA_USUARIO_PUB` SHALL contar, sobre los procesos de `PROCESOS_SISTEMAS`
con `JKMTWEB3=1`, aquellos con al menos un artículo de `ARTICULOS_HELPDESK` con `AUDIENCIA IN (0,2)`
que tenga una versión en `ARTICULOS_HELPDESK_VERSIONES` con `ESTADO='Publicado'`, reutilizando el
mismo criterio de `EXISTS` ya usado en `PROC_GET_PROCESOS_DASHD`/`PROC_GET_DOC_PROCESOS_DASHD`.

#### Scenario: Proceso sin artículo no cuenta como guía de usuario publicada
- **WHEN** un proceso de `PROCESOS_SISTEMAS` con `JKMTWEB3=1` no tiene ningún artículo asociado en
  `ARTICULOS_HELPDESK`
- **THEN** ese proceso SHALL NOT sumar a `GUIA_USUARIO_PUB`, pero SHALL sumar al denominador
  `TOTAL_PROCESOS_SISTEMA`

### Requirement: Guía técnica publicada sobre el universo JKMTWEB3=1
`GUIA_TECNICA_PUB` y `PCT_GUIA_TECNICA_PUB` SHALL contar, sobre los procesos de `PROCESOS_SISTEMAS`
con `JKMTWEB3=1`, aquellos con al menos un artículo de `ARTICULOS_HELPDESK` con `AUDIENCIA IN (1,2)`
que tenga una versión en `ARTICULOS_HELPDESK_VERSIONES` con `ESTADO='Publicado'`.

#### Scenario: Proceso con guía técnica publicada cuenta correctamente
- **WHEN** un proceso con `JKMTWEB3=1` tiene un artículo con `AUDIENCIA=1` y una versión
  `ESTADO='Publicado'`
- **THEN** ese proceso SHALL sumar a `GUIA_TECNICA_PUB`

### Requirement: Procesos con video publicado sobre el universo JKMTWEB3=1
`CON_VIDEO_PUB` y `PCT_CON_VIDEO_PUB` SHALL contar, sobre los procesos de `PROCESOS_SISTEMAS` con
`JKMTWEB3=1`, aquellos con al menos un artículo cuya versión publicada (`ESTADO='Publicado'`) tenga
`URL_VIDEO` no nulo.

#### Scenario: Proceso con video publicado cuenta correctamente
- **WHEN** un proceso con `JKMTWEB3=1` tiene una versión `ESTADO='Publicado'` con `URL_VIDEO` no nulo
- **THEN** ese proceso SHALL sumar a `CON_VIDEO_PUB`

### Requirement: Procesos sin ninguna documentación sobre el universo JKMTWEB3=1
`SIN_DOCUMENTACION` SHALL contar los procesos de `PROCESOS_SISTEMAS` con `JKMTWEB3=1` que no cumplen
ninguno de los criterios de `GUIA_USUARIO_PUB`, `GUIA_TECNICA_PUB` ni `CON_VIDEO_PUB`.

#### Scenario: Proceso sin ningún artículo publicado cuenta como sin documentación
- **WHEN** un proceso de `PROCESOS_SISTEMAS` con `JKMTWEB3=1` no tiene ninguna versión
  `ESTADO='Publicado'` que cumpla guía de usuario, guía técnica ni video
- **THEN** ese proceso SHALL sumar a `SIN_DOCUMENTACION`

### Requirement: Consumo del nuevo campo en el evento de carga
La función `cargarStatsConsultarDocumentacion` en `eventos/170771186-FORM_onLoad.js` SHALL leer el
campo `TOTAL_PROCESOS_SISTEMA` devuelto por `PROC_GET_STATS_CONSULTA_DASHD` como denominador de las 4
stat cards, en lugar del campo `TOTAL_PROCESOS_CON_ARTICULO` previo.

#### Scenario: Subtexto de las stat cards usa el denominador nuevo
- **WHEN** `cargarStatsConsultarDocumentacion` renderiza el subtexto "Z% de los procesos del sistema"
  de cada stat card
- **THEN** el cálculo de Z SHALL usar `TOTAL_PROCESOS_SISTEMA` como denominador

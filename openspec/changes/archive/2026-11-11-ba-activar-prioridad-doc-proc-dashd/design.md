## Context

`eventos/170771186-FORM_onLoad.js` tiene comentado (desde 2026-11-06, change
`ba-dashboard-doc-procesos-grilla-mock-sin-carrusel`) el bloque que llama
`WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', { P_DUMMY: 1 }, ...)` para poblar
`GRID_PRIORIDAD_DOC_PROC`, reemplazado por el array `mockGridPrioridadDocProc`. El procedure
`PROC_GET_PROCESOS_DASHD` (ver `dependencias/webservices/PROC_GET_PROCESOS_DASHD.md`) ya existe y ya
calcula las 11 columnas que la grilla espera.

`JKMT_DONDE_SE_USA('PROC_GET_PROCESOS_DASHD', NULL, NULL, NULL)` confirma que el único consumidor es
el webservice homónimo desde este mismo `FORM_onLoad` -- no hay otros formularios/browsers/reportes
dependiendo de su firma actual, así que ajustar su lógica interna no tiene impacto fuera de este
formulario.

## Goals / Non-Goals

- **Goal**: que la grilla "Prioridad por tickets" muestre datos reales, con las 3 columnas de guías
  (usuario/técnica/video) reflejando el estado real de `ARTICULOS_HELPDESK`/
  `ARTICULOS_HELPDESK_VERSIONES` para cada proceso.
- **Goal**: dejar el procedure revisado y corregido si se encuentra algún desvío entre su lógica y el
  modelo real de datos (cabecera `ARTICULOS_HELPDESK` + versiones `ARTICULOS_HELPDESK_VERSIONES`).
- **Goal**: que la columna de grilla hoy titulada "Consultas de uso" (`CONTROL_GRID_PRIORIDAD_4`,
  campo `MODULO`) refleje con precisión el dato que expone, renombrando su título a "Módulo".
- **Goal**: que `PRIORIDAD` suba cuando falte cualquiera de las 3 guías (usuario, técnica, video), no
  solo usuario/técnica como hoy.
- **Non-Goal**: `GRID_CONSULTAR_DOC_PROC` (vista "Consultar documentación") sigue mock a propósito
  (capability `mock-vista-consultar-documentacion`) -- no se toca en este change.
- **Non-Goal**: no se cambian columnas de entrada/salida del procedure (sigue recibiendo solo
  `P_DUMMY` y devolviendo las mismas 11 columnas + `RESULTADO`/`MENSAJE_ERROR`) -- el ajuste es
  puramente de lógica interna de cálculo.

## Decisions

### Restaurar la llamada real en el JS del evento
Descomentar el bloque `WebserviceJKMT.Ejecutar('PROC_GET_PROCESOS_DASHD', ...)` tal cual estaba (ya
sigue el patrón estándar: `mostrarSpinnerCarga` → `FuncionesGrillas.llenarGrilla` →
`ocultarSpinnerCarga`/`moverBusqueda`/`bindearBusquedaGrilla` en éxito, `ocultarSpinnerCarga` +
`BSAlert` en error) y eliminar el array `mockGridPrioridadDocProc` junto con la línea que lo carga a
la grilla. Comentar el bloque mock removido con fecha + autor, siguiendo la convención del repo de
"no borrar código, comentarlo" -- pero en este caso el bloque mock mismo ya cumplió su propósito
temporal y puede eliminarse directamente porque el bloque real que lo reemplaza ya documenta en un
comentario cuándo y por qué se había comentado (no hace falta duplicar el historial).

### Revisión del cálculo de GUIA_USUARIO / GUIA_TECNICA / VIDEO contra el modelo real
El modelo de datos tiene una cabecera (`ARTICULOS_HELPDESK`, con `AUDIENCIA` 0=usuario/1=técnica/
2=ambas y `URL_VIDEO`) y N versiones por artículo (`ARTICULOS_HELPDESK_VERSIONES`, cada una con su
propio `ESTADO`). `ARTICULOS_HELPDESK.ESTADO` es un campo propio de la cabecera (default
`'Borrador'`) separado del estado por versión -- el procedure actual NO lo usa para clasificar
Falta/Borrador/Publicada, solo usa existencia del artículo (para Falta/Borrador) y
`ARTICULOS_HELPDESK_VERSIONES.ESTADO = 'Publicado'` vía JOIN (para Publicada), lo cual es coherente
con el modelo cabecera+versiones: un artículo existe en estado "Borrador" por default hasta que
alguna de sus versiones se publica. Validar durante la implementación, repasando el cuerpo completo
de `PROC_GET_PROCESOS_DASHD`, que:
- Las 3 columnas filtran por el `AUDIENCIA` correcto (`GUIA_USUARIO` → `AUDIENCIA IN (0,2)`,
  `GUIA_TECNICA` → `AUDIENCIA IN (1,2)`, `VIDEO` → cualquier audiencia con `URL_VIDEO IS NOT NULL`
  salvo que el desarrollador confirme que video también debe filtrarse por audiencia).
- No haya artículos de otro `COD_PROCESO_SISTEMA` filtrándose por error (los `EXISTS` ya filtran por
  `:V_COD_PROCESO`, confirmar que se mantiene en cualquier ajuste).
- `TENDENCIA`/`DELTA_TICKETS_30D` sigan calculándose igual que hoy (fuera del foco de este change,
  pero conviene confirmar que no se rompen al tocar el bloque de guías). `PRIORIDAD` sí se ajusta --
  ver decisión siguiente.
Cualquier corrección puntual encontrada se aplica sobre el `CREATE OR ALTER PROCEDURE` existente, vía
el protocolo de `db-scripts/` (ver tasks.md) -- no se asume de antemano que hay un bug concreto, se
dimensiona recién al leer el cuerpo completo del SP en la etapa de apply.

### Confirmación: NOMBRE_PROCESO/RUTA_PROCESO ya están bien
`NOMBRE_PROCESO`/`RUTA_PROCESO` ya se obtienen de `PROCESOS_SISTEMAS.NOMBRE`/`.PROCESO` (confirmado
contra la BD real: para `COD_PROCESO_SISTEMA 170771186` el procedure ya devuelve
`"Dashboard Documentacion Procesos"` / `"abm/dashboardDocumentacionProcesos"`). Lo que se veía
incorrecto era el array mock (`mockGridPrioridadDocProc`, con procesos inventados), no el SP -- se
resuelve solo al restaurar la llamada real (punto 1 de este change). No requiere ningún ajuste
adicional sobre el procedure.

### Columna "Consultas de uso" -> "Módulo"
No existe en el modelo de datos ninguna métrica real de "cantidad de consultas" (ni sobre
`RECLAMOS` ni sobre `ARTICULOS_HELPDESK`); la columna `CONTROL_GRID_PRIORIDAD_4` del `form.json`
simplemente tiene el campo `MODULO` (ya calculado correctamente por el SP a partir de
`PROCESOS_SISTEMAS.MODULO_*`) con un título que no coincide. Se corrige únicamente el título de la
columna a "Módulo" vía `modificar_columna_grilla` -- no se toca el SP ni se agrega ninguna columna
nueva.

### Incluir VIDEO en el cálculo de PRIORIDAD
La fórmula actual solo suma nivel de prioridad por `GUIA_USUARIO` (+1 si no está publicada) y por la
combinación `GUIA_USUARIO AND GUIA_TECNICA` ambas no publicadas (+1 adicional), sin considerar
`VIDEO`. Se reemplaza por una versión simétrica que suma +1 por cada una de las 3 guías que no esté
publicada:

```sql
IF (GUIA_USUARIO <> 'Publicada') THEN
  V_NIVEL = V_NIVEL + 1;
IF (GUIA_TECNICA <> 'Publicada') THEN
  V_NIVEL = V_NIVEL + 1;
IF (VIDEO <> 'Publicada') THEN
  V_NIVEL = V_NIVEL + 1;
IF (V_NIVEL > 5) THEN
  V_NIVEL = 5;
```

El punto de partida de `V_NIVEL` (tercio de ranking por `TICKETS_30D`, ver bloque anterior en el SP)
no cambia -- la prioridad sigue combinando "cuántos tickets tiene el proceso" con "cuánta
documentación le falta", ahora contando las 3 guías por igual.

### Hallazgos durante la implementación (alcance agregado tras revisar la grilla con el desarrollador)

- **`MODULO` seguía hardcodeado en el pintado**: el evento
  `170772652-GRID_PRIORIDAD_DOC_PROC_ONPINTARCELDA.js` tenía un bloque remanente del change mock
  anterior que devolvía el literal `'15 <span class="text-muted">(65%)</span>'` para la columna
  `MODULO` sin mirar el valor real -- por eso, aun renombrando el título a "Módulo" (3.1), la celda
  seguía mostrando el texto fijo viejo. Se eliminó ese bloque (cae al `return valor;` genérico, que ya
  muestra el dato real que trae el SP).
- **`RUTA_PROCESO` para procesos de escritorio legacy**: confirmado con captura real de la grilla que
  para procesos no migrados a web (`PROCESOS_SISTEMAS.ES_PROCESO_WEB <> 1`) el SP devuelve el nombre
  de la clase Delphi (`TDlgConfiguracion`, `TFormComprobanteFactura`, etc.) sin ninguna aclaración,
  confundiendo con una ruta web rota. A pedido del desarrollador, se antepone el prefijo
  `"Escritorio: "` en esos casos (mismo script de `db-scripts/` que el fix de `PRIORIDAD`), dejando el
  dato real pero aclarando el tipo de proceso.

## Risks / Trade-offs

- El procedure recorre todos los `COD_PROCESO_SISTEMA` con tickets en los últimos 30 días con un
  `FOR SELECT` fila por fila y, por cada una, corre varios `EXISTS` adicionales -- aceptable para el
  volumen esperado (dashboard interno, no es una grilla de alto tráfico), no se optimiza en este
  change salvo que la medición real muestre un problema.
- Al no haber otros consumidores de `PROC_GET_PROCESOS_DASHD` (confirmado con `JKMT_DONDE_SE_USA`),
  el riesgo de romper algo fuera de este formulario es bajo.

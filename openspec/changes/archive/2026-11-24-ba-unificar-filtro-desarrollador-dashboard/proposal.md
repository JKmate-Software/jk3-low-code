**Tarea JKmate:** #6913 -- Unificar filtro por desarrollador en dashboardDetallexDesarrollador (COD_DESARROLLADOR en vez de COD_USUARIO)

## Why

El formulario `abm/dashboardDetallexDesarrollador` filtra hoy por `COD_USUARIO` (combo
`COMBO_DESARROLLADOR`, 5 procedures `*_DASH_X_DES`), mientras que `abm/misTareas` ya trabaja en el
dominio `COD_DESARROLLADOR` para el mismo concepto de "desarrollador". Esta inconsistencia bloquea
el change `openspec/changes/ba-redirigir-link-tablero-tareas-backlog` (tarea 1.2): no hay forma
documentada de leer una columna extra del dataset seleccionado en `ONSELECTITEM`, por lo que armar
el link `/abm/misTareas?desarrollador=COD_DESARROLLADOR` exige que el combo ya entregue
`COD_DESARROLLADOR` directamente como `value`.

## What Changes

- Cambiar el parámetro de entrada de los 5 procedures `PROC_GET_RESUMEN_DASH_X_DES`,
  `PROC_GET_TIPOS_TAREA_DASH_X_DES`, `PROC_GET_TICK_RESP_DASH_X_DES`,
  `PROC_GET_BACKLOG_DASH_X_DES` y `PROC_GET_CUMPLIM_DASH_X_DES` de `P_COD_USUARIO` a
  `P_COD_DESARROLLADOR`, resolviendo internamente `COD_USUARIO` (vía `USUARIOS`) donde la lógica
  existente lo necesite, sin cambiar el contrato `RESULTADO`/`MENSAJE_ERROR` ni el resultado de
  negocio. **BREAKING** (para cualquier consumidor externo del parámetro actual, aunque hoy no se
  encontró ninguno fuera de este mismo formulario — ver Impact).
- Renombrar el parámetro registrado en los 5 webservices autogenerados homónimos, de
  `P_COD_USUARIO` a `P_COD_DESARROLLADOR` (debe coincidir con el nombre real del parámetro del SP,
  ver nota en Impact).
- Cambiar `CAMPO_CLAVE_DATASET` del combo `COMBO_DESARROLLADOR` (170772709) de `COD_USUARIO` a
  `COD_DESARROLLADOR` (el `DATASET` SQL ya incluye esa columna). `CAMPO_DESC_DATASET` se mantiene
  en `ALIAS`.
- Actualizar `170771187-FORM_onLoad.js`, `170771187-FORM_SCRIPTS.js` y
  `170771187-170772709-COMBO_DESARROLLADOR_ONSELECTITEM.js` para pasar `cod_desarrollador` en vez
  de `cod_usuario` en las llamadas a los 5 webservices.

## Capabilities

### New Capabilities
(ninguna)

### Modified Capabilities
- `dashboard_detallex_desarrollador/vista-detalle-desarrollador`: el combo de selección de
  desarrollador y los 5 webservices que alimentan el dashboard pasan a trabajar en el dominio
  `COD_DESARROLLADOR` en vez de `COD_USUARIO`, sin cambiar ningún valor mostrado al usuario (mismo
  resultado de negocio).

## Impact

- **Código/formulario afectado:**
  - `abm/dashboardDetallexDesarrollador` (`COD_PROCESO_SISTEMA` 170771187): control
    `COMBO_DESARROLLADOR` (170772709), eventos `FORM_onLoad`, `FORM_SCRIPTS` y
    `COMBO_DESARROLLADOR_ONSELECTITEM`.
- **Tools MCP para el cambio estructural:** `modificar_control` (CAMPO_CLAVE_DATASET del combo),
  edición directa de los `.js` de eventos ya existentes (`eventos/`), seguido de
  `compilar_y_previsualizar` tras la tanda de cambios.
- **Cambios de BD:** sí -- `ALTER PROCEDURE` sobre los 5 procedures listados en "What Changes"
  (ver `db-scripts/`, no se ejecuta directo). Sin cambios de esquema de tablas.
- **Dependencias nuevas a declarar en `dependencias.json`:** ninguna -- los 5 webservices ya están
  linkeados al formulario, solo se les renombra un parámetro existente.
- **Consumidores existentes (`JKMT_DONDE_SE_USA`), por procedure modificado:**
  - `PROC_GET_RESUMEN_DASH_X_DES`: único consumidor es `abm/dashboardDetallexDesarrollador`
    (`FORM_onLoad`, `FORM_SCRIPTS`) -- riesgo ALTO (renombra parámetro de entrada), pero contenido
    dentro de este mismo change, que ya actualiza esos dos eventos.
  - `PROC_GET_TIPOS_TAREA_DASH_X_DES`: único consumidor es `abm/dashboardDetallexDesarrollador`
    (`FORM_SCRIPTS`) -- riesgo ALTO, mismo alcance que arriba.
  - `PROC_GET_TICK_RESP_DASH_X_DES`: único consumidor es `abm/dashboardDetallexDesarrollador`
    (`FORM_SCRIPTS`) -- riesgo ALTO, mismo alcance que arriba.
  - `PROC_GET_BACKLOG_DASH_X_DES`: único consumidor es `abm/dashboardDetallexDesarrollador`
    (`FORM_SCRIPTS`) -- riesgo ALTO, mismo alcance que arriba.
  - `PROC_GET_CUMPLIM_DASH_X_DES`: único consumidor es `abm/dashboardDetallexDesarrollador`
    (`FORM_SCRIPTS`) -- riesgo ALTO, mismo alcance que arriba.
  - No se encontró ningún consumidor externo a este formulario para ninguno de los 5 procedures
    (búsqueda por texto, `JKMT_DONDE_SE_USA`, puede tener falsos negativos con código muy reciente
    no indexado todavía, pero es la mejor evidencia disponible).
- **Nota de verificación pendiente en apply:** el parámetro del webservice
  `PROC_GET_RESUMEN_DASH_X_DES` ya coincide hoy con el nombre del parámetro del SP
  (`P_COD_USUARIO`, confirmado vía `consultar_parametros_webservice`); para los otros 4 webservices
  hay que confirmar lo mismo antes de renombrar (puede no coincidir, ver
  `jk3-javascript-conventions`).

## Context

Ver `proposal.md` -- Why. `abm/dashboardDesarrollo` está vacío hoy (sin controles, sin eventos
propios). `abm/pruebaAdjuntos` tiene, dentro de su form.json, 6 controles de nivel superior
(ORDEN 2 a 7) que forman el mockup del dashboard, ya con Chart.js funcionando pero datos
hardcodeados y JS de armado inline en cada `HTMLBOX`:

| Control en `pruebaAdjuntos` (ORDEN) | Tipo | Contenido |
|---|---|---|
| `CONTROL_FORM_170422502` (2) | HTMLBOX | Tarjetas Tickets Cerrados Hoy / Tareas Cerradas Hoy / Tickets Creados Hoy |
| `CONTROL_FORM_170422508` (3) | HTMLBOX | Banner "Reconocimiento de la semana" |
| `CONTROL_FORM_170422505` (4, PANEL) → `CONTROL_FORM_170422506` | PANEL con HTMLBOX | "Cerrados vs. creados - últimos 7 días" (`cerradosVsCreadosChart`) |
| `CONTROL_FORM_170422504` (5, PANEL) → `CONTROL_FORM_170422507` | PANEL con HTMLBOX | 7d/30d + "Últimas 4 semanas" (`tiempoResolucionChart`) |
| `CONTROL_FORM_170422510` (6, PANEL) → `CONTROL_FORM_170422511` | PANEL con HTMLBOX | "Salud del backlog" |
| `CONTROL_FORM_170422512` (7, PANEL) → `CONTROL_FORM_170422513` | PANEL con HTMLBOX | "Calidad" |

El resto de los controles de `pruebaAdjuntos` (ORDEN 8 en adelante, y el modal de adjuntar
archivos) es la pantalla de detalle de ticket -- no forma parte del dashboard y no se toca ni se
usa de referencia.

Ya existen en el sistema dashboards de tickets análogos (`abm/misTicketsInterno`,
`abm/dashboardTicketsInterno`) que resuelven el mismo problema de layout (título + breadcrumb en
`FORM_ONLOAD`, estadísticas vía `WebserviceJKMT.Ejecutar` contra `PROC_GET_DASH_TICKETS_ADMIN`/
`PROC_GET_DASH_TICKETS_INICIO`/`PROC_GET_CANT_X_PRIORIDAD`/`PROC_GET_ACTIVIDAD_RECIENTE`) -- estos
procedimientos son la referencia de estilo y de tablas para los 6 procedimientos nuevos de este
change: usan `RECLAMOS`/`DET_RECLAMOS_CLIENTES`/`RESULTADOS_RECLAMOS`/`ESTADOS_RECLAMOS`
(tickets) y devuelven directamente sus columnas de salida por `SUSPEND`, sin el contrato
`RESULTADO`/`MENSAJE_ERROR` (son lecturas simples, mismo criterio que `firebird-conventions`
reserva para SPs de alta/baja/modificación). Las tareas de desarrollador viven en `ASIGNACION_JK3`
(`COD_ASIGNACION_JK3`, `COD_DESARROLLADOR`, `ESTADO_ASIGNACION`, `FECHA_HORA_CREA`,
`COD_TIPO_ASIGNACION_JK3`, `PRIORIDAD`, `HORAS_ESTIMADAS`) -- confirmado por consulta directa al
esquema, sin explorar más allá de esa tabla.

## Goals / Non-Goals

**Goals:**
- Mover el layout/HTML del mockup de `pruebaAdjuntos` a `dashboardDesarrollo` sin reescribirlo.
- Sacar la inicialización de cada gráfico del `HTMLBOX` y ponerla en el ciclo de vida del
  formulario (`FORM_ONLOAD`/`FORM_SCRIPTS`).
- Reemplazar los 6 bloques de datos hardcodeados por 6 stored procedures nuevos.
- Agregar el encabezado estándar (título + breadcrumb) como en el resto del portal.

**Non-Goals:**
- No se rediseña el mockup -- el diseño visual ya está definido (tarea 5966, "Fuera de alcance").
- No se agregan métricas nuevas no contempladas en el mockup.
- No se toca `abm/pruebaAdjuntos` (ni se limpia el mockup ahí, ni se remueve nada).
- No se resuelve el link real al "Mockup de Claude Design" que la tarea 5966 deja pendiente de
  adjuntar -- se usa `abm/pruebaAdjuntos` como fuente de verdad del layout, tal como pidió el
  desarrollador que armó este change.

## Decisions

### El HTMLBOX no vuelve a cargar Chart.js/plugin -- ya está cargado por la plantilla del portal
A diferencia de `pruebaAdjuntos` (donde cada `HTMLBOX` trae su propio
`<script src="https://cdn.jsdelivr.net/npm/chart.js">`, igual que el control "info derecha" del
mismo formulario carga `bootstrap.bundle.min.js` por CDN dentro de su `HTMLBOX`), la plantilla
estándar del portal (`COD_PLANTILLA_JK3` 170424) que usa `abm/dashboardDesarrollo` ya carga
Chart.js/plugin globalmente -- confirmado por el desarrollador. Los `HTMLBOX` nuevos de
`abm/dashboardDesarrollo` conservan únicamente el `<canvas>` de cada gráfico, sin ningún
`<script>` propio: ni el de carga de la librería (redundante, la plantilla ya la trae) ni el de
armado con datos hardcodeados (se mueve a `FORM_SCRIPTS`, ver sección "Un stored procedure nuevo
por bloque" más abajo y `tasks.md` 5.2). Alternativa descartada: copiar el `<script src>` tal cual
trae `pruebaAdjuntos` "por las dudas" -- se descarta porque el desarrollador confirmó que es
redundante en esta plantilla, y cargar la misma librería dos veces no aporta nada.

### Un stored procedure nuevo por bloque, sin contrato RESULTADO/MENSAJE_ERROR
Se crean 6 procedures (`PROC_GET_DASH_DES_RESUMEN`, `PROC_GET_DASH_DES_RECONOC`,
`PROC_GET_DASH_DES_TENDENCIA`, `PROC_GET_DASH_DES_TIEMPO_RES`, `PROC_GET_DASH_DES_BACKLOG`,
`PROC_GET_DASH_DES_CALIDAD`), uno por bloque -- mismo criterio de granularidad que ya usan los
dashboards de tickets existentes (un procedure por sección, no uno monolítico). Ninguno lleva el
contrato `RESULTADO`/`MENSAJE_ERROR`: son lecturas (`PROC_GET_*`), mismo patrón que
`PROC_GET_DASH_TICKETS_ADMIN`/`PROC_GET_DASH_TICKETS_INICIO`, que tampoco lo llevan. Alternativa
descartada: un único procedure que devuelva las 6 secciones en un solo dataset -- se descarta
porque acopla la carga de los 6 bloques (un error en cualquiera de las 6 secciones rompería el
dashboard entero) y no sigue el patrón ya usado en los dashboards de tickets existentes.

### Nombres de procedure: `DASH_DES`, no `DASH_DEV` ni `DASH_DESARROLLO`
Firebird 3 limita los identificadores a 31 caracteres. `PROC_GET_DASH_DESARROLLO_*` excede ese
límite (32+ caracteres) para varios sufijos, así que hace falta abreviar "Desarrollo". La primera
abreviatura probada (`DASH_DEV`, ej. `PROC_GET_DASH_DEV_TIEMPO_RES`) se descartó: `DEV` ya es la
abreviatura establecida en esta base para "Devolución" (`PROC_DEV_SALDO_A_FAV_X_COD_JK3`,
`PROC_CALCULO_DEVENGA_CUOTAS_DEV`, `PROC_CALC_DEVENGA_CUOTAS_SN_DEV`,
`PROC_CUENTAS_DEBE_DEV_SALFAVOR`, `PROC_GET_RENDIMIENTO_DEV`, confirmado por consulta directa a
`RDB$PROCEDURES`), así que reusarla para "Desarrollo" genera confusión semántica real, aunque no
haya colisión de nombre completo. Se usa `DASH_DES` en su lugar (mismo largo, ej.
`PROC_GET_DASH_DES_TIEMPO_RES`, 28 caracteres) -- deja el mismo margen para los sufijos más largos
sin reutilizar una abreviatura ya cargada de otro significado.

### IDs de los controles nuevos
Se asignan IDs descriptivos (no autogenerados tipo `CONTROL_FORM_<n>`) para que coincidan con los
que citan `specs/dashboard_desarrollo/dashboard-estadisticas-equipo/spec.md` y `tasks.md`:
`TITULO_DASHBOARD_DESARROLLO`, `HTMLBOX_STATS_HOY`, `HTMLBOX_RECONOCIMIENTO_SEMANA`,
`PANEL_TENDENCIA_7D`/`HTMLBOX_TENDENCIA_7D`, `PANEL_TIEMPO_RESOLUCION`/`HTMLBOX_TIEMPO_RESOLUCION`,
`PANEL_SALUD_BACKLOG`/`HTMLBOX_SALUD_BACKLOG`, `PANEL_CALIDAD`/`HTMLBOX_CALIDAD`.

## Risks / Trade-offs

- [Las columnas exactas de `ASIGNACION_JK3` para "tareas cerradas hoy"/"tareas vencidas o por
  vencer" no están confirmadas -- el estado de cierre (`ESTADO_ASIGNACION`) y la fecha de cierre
  efectiva no se relevaron en detalle en esta propuesta] → cada script en
  `db-scripts/dashboardDesarrollo/pendientes/` confirma contra el esquema real (`query_database`)
  los valores válidos de `ESTADO_ASIGNACION` y de qué columna sale la fecha de cierre antes de
  escribirse, y queda sujeto a confirmación del desarrollador antes de aplicarse. (Aplica a
  `PROC_GET_DASH_DES_RESUMEN`/`PROC_GET_DASH_DES_BACKLOG`.)
- [6 procedures nuevos es más superficie de BD que un único procedure] → aceptado a propósito
  (ver Decisions) porque aísla fallas por bloque y sigue el patrón ya vigente.
- [El "Mockup de Claude Design" que menciona la tarea 5966 no se linkeó nunca] → se usa
  `pruebaAdjuntos` como layout de referencia (ya es el mismo contenido, según lo pedido al armar
  este change); si apareciera el link del mockup y difiriera del HTML de `pruebaAdjuntos`, hay que
  revisar este change antes de aplicarlo.

## Open Questions

- Valor(es) exacto(s) de `ESTADO_ASIGNACION` que representan "tarea cerrada" y la columna de
  fecha de cierre a usar en `PROC_GET_DASH_DES_RESUMEN`/`PROC_GET_DASH_DES_BACKLOG` -- se resuelve
  al escribir cada script en `db-scripts/dashboardDesarrollo/pendientes/`, consultando el esquema
  real; no cambia el alcance ni las specs de este change.

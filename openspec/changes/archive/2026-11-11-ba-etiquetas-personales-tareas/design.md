## Context

`abm/misTareas` ya resuelve el ABM de etiquetas personales (`misTareas/etiquetas-personales-usuario`):
tabla `ETIQUETAS_PERSONALES` (`COD_ETIQUETAS_PERSONALES`, `COD_USUARIO`, `NOMBRE`, `COLOR`,
`FECHA_ALTA`), con `PROC_LIST_ETIQUETAS_PERSONALES`/`PROC_INS_ETIQUETA_PERSONAL`/
`PROC_DEL_ETIQUETA_PERSONAL` ya linkeados al formulario. `COLOR` es una clase `badge-*` de la
Plantilla "Portal de Tickets" (o `NULL` para "sin color"), no un valor de color libre.

No existe hoy ninguna relación entre `ASIGNACION_JK3` (tareas) y `ETIQUETAS_PERSONALES`. Los
listados/kanban de tareas se alimentan de `GET_ACTUAL_HORARIOS_DES` y
`GET_ASIGNACION_DESARROLLADORES`, el segundo con `LEFT JOIN` contra el primero. Ver proposal.md -
Impact para el detalle de consumidores relevados con `JKMT_DONDE_SE_USA` (riesgo BAJO en ambos:
solo se agregan columnas de salida).

**Actualización 2026-11-10**: el desarrollador redujo el alcance de hasta 3 etiquetas por tarea a 1
sola, descartando el modelo de tabla puente + columnas repetidas y el selector modal-sm + input
search evaluados originalmente.

## Goals / Non-Goals

**Goals:**
- Modelar la asociación tarea-etiqueta con una columna FK simple en `ASIGNACION_JK3` (decisión ya
  tomada con el desarrollador, no una alternativa a evaluar en este documento).
- Mantener los procedures modificados retrocompatibles: mismos parámetros de entrada, mismas
  columnas de salida existentes, solo se agregan columnas/parámetros nuevos al final.
- Reusar el dato de etiqueta que ya trae `GET_ACTUAL_HORARIOS_DES` para precargar el modal de
  edición y para pintar el modal de detalle, sin una consulta adicional dedicada a "etiqueta de
  esta tarea".

**Non-Goals:**
- No se rediseña el ABM de etiquetas personales (`misTareas/etiquetas-personales-usuario`).
- No se modela más de 1 etiqueta por tarea — si surge esa necesidad a futuro, es un change aparte
  (cambiaría la columna FK simple a un modelo de tabla puente).

## Decisions

### Modelo de datos: columna FK simple en ASIGNACION_JK3

`ASIGNACION_JK3.COD_ETIQUETAS_PERSONALES INTEGER NULL`, FK a `ETIQUETAS_PERSONALES`. Al ser máximo
1 etiqueta por tarea, no hace falta tabla puente ni PK compuesta.

`GET_ACTUAL_HORARIOS_DES` y `GET_ASIGNACION_DESARROLLADORES` agregan al final de su `RETURNS`:
`ETIQUETA_NOMBRE VARCHAR(100)`, `ETIQUETA_COLOR VARCHAR(20)` (mismos tipos/tamaños que
`ETIQUETAS_PERSONALES.NOMBRE`/`COLOR`), armados con un `LEFT JOIN` simple contra
`ETIQUETAS_PERSONALES` por `COD_ETIQUETAS_PERSONALES`.

**Alternativas descartadas**:
- Tabla puente `ASIGNACION_JK3_ETIQUETA` + columnas repetidas `ETIQUETA1..3_NOMBRE/COLOR`: diseño
  original para máx. 3 etiquetas, descartado al reducirse el alcance a 1 sola.
- Columna `LIST()` parseable (`"nombre~color"`): no hace falta evaluarla ya con una sola etiqueta,
  la columna simple es más directa.

### Persistencia: extender el procedure existente de alta/edición de tarea

Se agrega un parámetro nullable `P_COD_ETIQUETAS_PERSONALES` al procedure ya existente que hace el
alta/edición de `ASIGNACION_JK3`, que persiste directamente ese valor en la columna
`COD_ETIQUETAS_PERSONALES` del registro de la tarea. No se crea un procedure ni webservice nuevo
de persistencia — a diferencia del diseño original (`PROC_INS_ASIG_JK3_ETIQUETA` con DELETE+INSERT
contra tabla puente), que quedaba descartado junto con el modelo de tabla puente.

### Precarga en el modal de edición y en el detalle: sin SP nuevo

El modal de edición y el modal de detalle ya reciben el registro completo de la tarea (incluidas
las columnas `ETIQUETA_NOMBRE`/`ETIQUETA_COLOR` de `GET_ACTUAL_HORARIOS_DES`/
`GET_ASIGNACION_DESARROLLADORES`) al abrirse desde el listado/kanban ya cargado. El JS de apertura
de cada modal arma el select de etiqueta (edición) o la fila "Etiqueta" (detalle) a partir de esas
columnas, sin necesidad de un `PROC_GET_*` adicional ni de un viaje a servidor extra.

## Risks / Trade-offs

- **RETURNS más ancho en dos procedures de alto uso** (4 formularios consumidores según
  `JKMT_DONDE_SE_USA`, ver proposal.md) → Mitigación: solo se agregan columnas, ningún consumidor
  existente lee por posición completa de columna (`SELECT *` sin mapeo) sin que ya tolere columnas
  nuevas agregadas; riesgo clasificado BAJO.
- **Modificar un procedure de alta/edición ya existente y de uso general** (en vez de un SP
  dedicado nuevo) → Mitigación: el parámetro nuevo es nullable y no cambia el comportamiento para
  los llamadores existentes que no lo envían; es la misma garantía de retrocompatibilidad que ya
  aplica a los otros dos procedures modificados.
- **Reducción de 3 a 1 etiqueta por tarea** → si en el futuro se pide más de 1 etiqueta, requeriría
  una migración de esquema (columna FK simple → tabla puente); no se modela ahora por no ser un
  requirement actual.

## Context

Ver `proposal.md` - Why. `PROC_GET_TICKETS_ADMIN_PORTAL` alimenta hoy la grilla de
`abm/misTicketsInterno` sin ningún dato de presupuestos. El criterio de "pendiente" para un
presupuesto ya existe implementado en `PROC_GET_PRES_TICKET_PORTAL` (dependencia de
`abm/detalleTicketInterno`) -- no se redefine acá, se replica.

**Corrección post-investigación (tarea 1.1/1.2):** la hipótesis original de este change (tablas
`PRESUPUESTOS`/`DET_PRESUPUESTOS` y `PROC_ASOC_PRESUPUESTO_RECLAMO`) no corresponde a objetos
reales de la base. El camino real, confirmado con `extract_ddl` contra
`RECLAMOS_COMPROBANTES`/`COMPROBANTES` y el código de `PROC_GET_PRES_TICKET_PORTAL`, es:
`RECLAMOS_COMPROBANTES` (FK `COD_RECLAMO` → `RECLAMOS`, FK compuesta a `COMPROBANTES`) join
`COMPROBANTES` (`ANULADO` SMALLINT) join `TIPOS_COMPROBANTES` (`TIPO_COMPROBANTE = 'Presupuesto'`).
El estado "pendiente" no es un código de estado separado: es `RECLAMOS_COMPROBANTES.APROBADO IS
NULL` (`APROBADO = 1` aprobado, `= 0` rechazado, `NULL` pendiente). El resto de las decisiones de
este documento (dónde calcular, tipo de dato, dónde pintar) no cambia.

## Goals / Non-Goals

**Goals:**
- Agregar `TIENE_PRESUPUESTO_PENDIENTE` a `PROC_GET_TICKETS_ADMIN_PORTAL` sin alterar ninguna de
  sus columnas/parámetros existentes.
- Pintar la fila en el evento de grilla correspondiente usando ese campo.

**Non-Goals:**
- No se toca `PROC_ASOC_PRESUPUESTO_RECLAMO` ni el flujo de aprobación/rechazo de presupuestos.
- No se agrega columna visible nueva a la grilla (ver `proposal.md` - Fuera de alcance).

## Decisions

- **Dónde calcular el indicador**: dentro de `PROC_GET_TICKETS_ADMIN_PORTAL` (set-based, un
  `EXISTS` contra `PRESUPUESTOS`/`DET_PRESUPUESTOS` por `COD_RECLAMO`), no en el JS del cliente.
  Alternativa descartada: traer los presupuestos aparte y cruzarlos en JS -- se descarta porque
  multiplicaría llamadas a webservice por fila (prohibido por convención, ver
  `jk3-javascript-conventions` "Llamadas en bloque") en vez de una sola pasada set-based en el SP.
- **Criterio de "pendiente"**: antes de escribir el script SQL, el desarrollador debe releer el
  browser/webservice que usa `abm/detalleTicket` para confirmar el valor exacto (código o texto)
  que identifica el estado "pendiente" en `PRESUPUESTOS`/`DET_PRESUPUESTOS`, y usar el mismo
  valor/columna acá -- no asumir un nombre de estado sin verificarlo.
- **Tipo de dato del indicador**: `SMALLINT` (0/1), siguiendo la convención de flags booleanos de
  `firebird-conventions`.
- **Pintado de fila**: ~~evento `ONPINTARCELDA` del browser~~ -- descartado dos veces (ver recorrido
  completo en tasks.md 3.1/3.2): primero porque `GRID_MISTICKETS` es un `SELGRID` nativo sin
  browser, poblado 100% desde `eventos/170421179-FORM_SCRIPTS.js`; después, incluso creando el
  evento a nivel columna (sugerencia del desarrollador), se confirmó que la función ni se registra
  en runtime para esta grilla (no usa binding declarativo de columnas). ~~`FuncionesGrillas.pintarFila`~~
  y un ~~`MutationObserver`~~ sobre el contenedor de la grilla tampoco funcionaron -- el segundo
  además **colgó el render de la grilla** (confirmado 2 veces, revertido de inmediato).

  ~~Hornear el `background` en el HTML de cada columna dentro de `armarFilasGrilla`~~ -- funcionaba
  (sobrevivía carga inicial, filtros y paginado nativo), pero el desarrollador lo revirtió por no
  querer ese código y pidió seguir el patrón ya usado en su propio formulario
  `1600113926-control_horarios_desarrolladores`, que resuelve esto con `ONPINTARCELDA`.

  **Mecanismo final:** revisando el código fuente real de la plataforma incluido en ese formulario
  (`api/cFuncionesGrillas.js`) se encontró por qué el intento anterior de `ONPINTARCELDA` (a nivel
  columna) nunca se disparaba: el motor busca `window[ID_GRILLA.toUpperCase() + "_ONPINTARCELDA"]`
  -- un evento a nivel de **toda la grilla** (`crear_evento_control` sobre el control grilla,
  `COD_TIPO_EVENTO=4000`), no de una columna puntual (`crear_evento_columna_grilla`). El formulario
  de referencia resuelve el pintado así: dentro de `onPintarCelda` (con `setTimeout` de por medio),
  recorre `FuncionesGrillas.data(id).filas` y pinta con `FuncionesGrillas.pintarFila(id, color, idx)`
  cada fila que matchea una condición -- usando el índice que la propia plataforma maneja
  internamente, no uno armado a mano, por lo que el problema de "índice global vs. posición visible"
  que rompía el intento anterior con `obtenerFila` no aplica acá. Implementación: evento
  `onPintarCelda` creado con `crear_evento_control` sobre `GRID_MISTICKETS` (control
  `17042216`, no una columna), que genera `GRID_MISTICKETS_ONPINTARCELDA`. Usa el parámetro `item`
  (la fila completa) para chequear `TIENE_PRESUPUESTO_PENDIENTE === 1` y el parámetro `fila` (el
  índice que entrega el propio evento) para `FuncionesGrillas.pintarFila('GRID_MISTICKETS',
  '#fffdf0', fila)`.

## Risks / Trade-offs

- [El cambio de `PROC_GET_TICKETS_ADMIN_PORTAL` es DDL (ALTER PROCEDURE) y no puede ejecutarse
  directo] → el script se escribe en
  `db-scripts/misTicketsInterno/pendientes/agregar-tiene-presupuesto-pendiente.sql` y espera
  confirmación explícita del desarrollador antes de aplicarse (protocolo de `CLAUDE.md` -
  "Seguridad de datos").
- [Criterio de "pendiente" mal replicado] → verificar contra el código real de
  `abm/detalleTicket` antes de escribir el `WHERE`/`EXISTS`, no inferirlo del nombre de columna.
- [Otros consumidores de `PROC_GET_TICKETS_ADMIN_PORTAL` además de `abm/misTicketsInterno`] →
  agregar una columna nueva a un SP existente es de riesgo BAJO (ver tabla de riesgo de
  `jkmate-propose`), pero igual se corre `JKMT_DONDE_SE_USA(PROCEDIMIENTO_IN => 'PROC_GET_TICKETS_ADMIN_PORTAL')`
  antes de aplicar, para confirmar que ningún consumidor rompe por la columna nueva.

## Migration Plan

1. Escribir el script `ALTER PROCEDURE PROC_GET_TICKETS_ADMIN_PORTAL` en
   `db-scripts/misTicketsInterno/pendientes/`.
2. Confirmar con el desarrollador y aplicarlo (o esperar que lo aplique manualmente), moviendo el
   archivo a `aplicados/` con prefijo de fecha.
3. Editar/crear el evento `ONPINTARCELDA` del browser de la grilla.
4. `compilar_y_previsualizar` y revisar `form.json`/`form.html` con una lectura fresca.

No hay rollback de datos (solo se agrega una columna de lectura calculada) -- si hace falta
revertir, se restaura la versión anterior del SP y del evento.

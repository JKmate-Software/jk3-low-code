**Tarea JKmate:** #5900 -- Formulario "Listado de Deuda por Zona Detallado" (fecha desde/hasta + imprimir) + grilla para generar cuotas periódicas pendientes

## Why

Cobranzas necesita un formulario para emitir el reporte "Listado de Deuda por Zona Detallado" (reemplazo
del antiguo "Padrón de Cobranzas"), que muestra deuda por zona y por afiliado para un rango de fechas.
El reporte se alimenta de `CUOTAS_PERIODICAS_HASTA`, una proyección en memoria: si un afiliado todavía
no tiene generada (insertada) la cuota periódica del período consultado, no sale correctamente en el
listado. Hoy no hay ninguna pantalla que permita disparar esa generación real desde este flujo, así que
el formulario también debe incluir una acción para generar las cuotas periódicas pendientes de las
categorías que el usuario elija, reusando el mecanismo de generación que ya existe en el sistema.

## What Changes

- Crear el formulario `listadoDeudaPorZonaDetallado` (ya tomado/checkouteado, actualmente vacío) con:
  - Inputs de fecha "Fecha Desde" y "Fecha Hasta".
  - Botón "Imprimir" que ejecuta el reporte `listadoDeudaPorZonaDetallado.mrt`, alimentado por
    `PROC_LIST_PADRON_COBRANZA` (detalle por afiliado) y `PROC_PADRON_COB_RESUMEN` (resumen por zona),
    pasando `FECHA_DESDE`/`FECHA_HASTA` del formulario, `FECHA_PUNITORIO: NULL` (listado sin cálculo de
    punitorio -- confirmado con el desarrollador), y `COD_CAT_CUOTA_PERIODICA`/`COD_ENTIDAD_CONVENIO`
    en `NULL` (sin filtro).
  - Grilla `GRILLA_CATEGORIAS` con las categorías de `CAT_CUOTAS_PERIODICAS`, con selección múltiple de
    filas. Requiere un webservice que liste esa tabla: reusar uno existente si ya hay uno equivalente
    en el sistema, o si no existe, dar de alta un SP simple `PROC_GET_CAT_CUOTAS_PERIODICAS` (SELECT
    sobre la tabla) siguiendo el protocolo de `db-scripts/` (ver Impact).
  - El propio botón "Imprimir" (`BTN_IMPRIMIR`), antes de emitir el reporte, genera internamente las
    cuotas periódicas pendientes de las categorías seleccionadas en `GRILLA_CATEGORIAS` (o de todas,
    si no se seleccionó ninguna) hasta la fecha de "Fecha Hasta", reusando los webservices ya
    existentes `genfiltro` + `InsertTablaTempFiltro` + `GENERAR_CUOTAS_PER_GRAL` (mecanismo ya usado
    en otra pantalla del sistema -- no se crean stored procedures nuevos). No hay un botón separado
    de "generar cuotas": es un paso interno y silencioso (spinner único) que debe concluir con éxito
    antes de que se ejecute el reporte; si falla, el reporte no se emite.
- Vincular como dependencias del formulario los tres webservices anteriores más los que expongan
  `PROC_LIST_PADRON_COBRANZA` y `PROC_PADRON_COB_RESUMEN`, y el reporte `listadoDeudaPorZonaDetallado`.

## Capabilities

### New Capabilities
- `listado_deuda_por_zona_detallado/listado-deuda-zona`: emisión del reporte de deuda por zona/afiliado
  para un rango de fechas, sin cálculo de punitorio.
- `listado_deuda_por_zona_detallado/generacion-cuotas-periodicas-pendientes`: selección de categorías de
  cuota periódica en grilla y generación de las cuotas pendientes de esas categorías (o de todas) hasta
  una fecha de corte.

### Modified Capabilities
(ninguna -- formulario nuevo, sin specs existentes que modificar)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1125813952-listadoDeudaPorZonaDetallado/` (ya tomado, sin
  controles ni dependencias todavía).
- **Tools MCP de estructura**: `crear_control` (inputs de fecha, botón "Imprimir", grilla y sus
  columnas), `agregar_columna_grilla`, `crear_evento_control` (un único evento de click en
  `BTN_IMPRIMIR` que genera cuotas y luego emite el reporte), `compilar_y_previsualizar` al final del
  lote de cambios.
- **BD**: sin cambios de esquema para el reporte ni para la generación de cuotas (SPs ya existentes).
  Depende de que `PROC_LIST_PADRON_COBRANZA` (con el campo `PERIODOS` ya agregado) esté compilado en la
  base de destino antes de dar el reporte por probado -- verificar antes de cerrar la tarea, no es un
  cambio a aplicar desde este change. Posible cambio de esquema puntual: si no existe ya un webservice/
  browser que liste `CAT_CUOTAS_PERIODICAS`, se necesita un SP nuevo `PROC_GET_CAT_CUOTAS_PERIODICAS`
  (SELECT simple) -- de ser así, el script se escribe en
  `db-scripts/listadoDeudaPorZonaDetallado/pendientes/` y espera confirmación explícita del
  desarrollador antes de ejecutarse (regla dura de `CLAUDE.md`, ver `tasks.md`).
- **Dependencias nuevas a declarar en `dependencias/dependencias.json`**: webservices que expongan
  `genfiltro`, `InsertTablaTempFiltro`, `GENERAR_CUOTAS_PER_GRAL`, `PROC_LIST_PADRON_COBRANZA`,
  `PROC_PADRON_COB_RESUMEN` y el listado de `CAT_CUOTAS_PERIODICAS`, y el reporte
  `listadoDeudaPorZonaDetallado`. Ninguno se encontró declarado en las dependencias de los formularios
  actualmente montados en este workspace -- confirmar sus nombres reales de webservice/reporte en la
  instancia antes de linkear (ver design.md).

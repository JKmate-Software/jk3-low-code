## Context

Ver `proposal.md - Why` para la motivación. El formulario `1125813952-listadoDeudaPorZonaDetallado`
está tomado pero vacío (sin controles ni dependencias). El reporte `listadoDeudaPorZonaDetallado.mrt`
y los SPs `PROC_LIST_PADRON_COBRANZA`/`PROC_PADRON_COB_RESUMEN` que lo alimentan ya existen (según la
tarea JKmate #5900), igual que el mecanismo de generación real de cuotas periódicas
(`genfiltro`/`InsertTablaTempFiltro`/`GENERAR_CUOTAS_PER_GRAL`), reusado de otra pantalla del sistema
según código de referencia aportado por el desarrollador.

## Goals / Non-Goals

**Goals:**
- Montar los controles del formulario y sus eventos para emitir el reporte y para disparar la
  generación real de cuotas periódicas pendientes por categoría.
- Linkear como dependencias los webservices/reporte que el formulario termina invocando.

**Non-Goals:**
- No se diseña ni crea ningún stored procedure nuevo — todos los SPs involucrados (los dos del
  reporte y los tres de generación de cuotas) ya existen.
- No se rediseña el reporte `.mrt` (layout ya armado, fuera de alcance de este change).
- No se decide acá el layout Bootstrap/RESPONSIVE de cada control — se resuelve en la tarea de
  `crear_control` siguiendo la convención `col-md-*` existente del repo.

## Decisions

### IDs de control propuestos
Para mantener consistencia con el código de referencia que ya usa `$("#fecha_hasta")` y
`$("#GRILLA_CATEGORIAS table")` literalmente, se preservan esos IDs en minúscula/mayúscula tal
cual, y se completan los que faltaban:
- `fecha_desde`, `fecha_hasta`: inputs de fecha.
- `BTN_IMPRIMIR`: botón único que dispara todo el flujo (generación de cuotas pendientes + emisión
  del reporte).
- `GRILLA_CATEGORIAS`: grilla de categorías de `CAT_CUOTAS_PERIODICAS`, con selección múltiple de
  filas habilitada (`FuncionesGrillas` / DataTable `modoMultiseleccion`).

No hay un control `BTN_GENERAR_CUOTAS` separado: la generación de cuotas es un paso interno del
evento de `BTN_IMPRIMIR`, no una acción propia del usuario.

### Fuente de datos de GRILLA_CATEGORIAS
La tarea original de desarrollo instruye buscar primero si ya existe un webservice/browser que
liste `CAT_CUOTAS_PERIODICAS` para otra pantalla del sistema (búsqueda acotada, 1-2 intentos con
`search_objects`/`listar_webservices`/`listar_browsers`, ver `AGENTS.md` del formulario). Si existe,
se reusa. Si no existe ninguno, se necesita un SP nuevo simple (`PROC_GET_CAT_CUOTAS_PERIODICAS`,
un `SELECT` sobre la tabla) -- por ser DDL, el script se escribe en
`db-scripts/listadoDeudaPorZonaDetallado/pendientes/` y no se ejecuta contra la base sin
confirmación explícita del desarrollador (regla dura de `CLAUDE.md`). Recién con esa confirmación
(y el script movido a `aplicados/`) se da de alta el webservice sobre ese SP y se linkea a la grilla.

### Naming de los webservices nuevos a linkear
`PROC_LIST_PADRON_COBRANZA` y `PROC_PADRON_COB_RESUMEN` se linkean como webservices con el mismo
nombre exacto del SP que exponen (convención del repo: sin prefijo, igual al SP — ver
`jk3-javascript-conventions`), vía `crear_webservice_desde_procedure` (idempotente, reutiliza si ya
existe).

### Reuso del mecanismo de generación de cuotas, sin SP nuevo, embebido en "Imprimir"
`genfiltro`, `InsertTablaTempFiltro` y `GENERAR_CUOTAS_PER_GRAL` se reusan tal cual — el código de
referencia aportado ya da la firma completa de los tres. Ya no se disparan desde un botón propio:
son el primer tramo del evento de click de `BTN_IMPRIMIR`. Ese evento ejecuta, en orden y con un
único spinner visible durante todo el proceso:
1. `genfiltro` → `InsertTablaTempFiltro` (por cada fila seleccionada en `GRILLA_CATEGORIAS`, solo si
   hay selección) → `GENERAR_CUOTAS_PER_GRAL` con `FECHA_HASTA_EMISION` = `fecha_hasta` y
   `FILTRO_CAT_CUOTAS` solo si hubo selección.
2. Recién si ese paso concluye con éxito, se ejecuta el reporte `listadoDeudaPorZonaDetallado.mrt`
   (ver capability `listado-deuda-zona`).

Si la generación falla, el reporte no se emite — se oculta el spinner y se notifica el error. No se
muestra ningún aviso intermedio de "Generación concluida." (confirmado con el desarrollador): el
spinner cubre todo el proceso combinado y el resultado visible para el usuario es directamente el
reporte abierto.

### FECHA_PUNITORIO en NULL
Confirmado con el desarrollador: el reporte se emite **sin** cálculo de punitorio
(`FECHA_PUNITORIO: undefined/NULL`), no con la fecha de corte. Ver `proposal.md - What Changes`.

## Risks / Trade-offs

- **[Riesgo]** Los webservices `genfiltro`/`InsertTablaTempFiltro`/`GENERAR_CUOTAS_PER_GRAL` no
  aparecen declarados en las dependencias de ningún formulario actualmente montado en este
  workspace (se buscó localmente antes de escribir esta propuesta) → **Mitigación**: en la fase de
  apply, verificar con `listar_webservices`/`get_dependencies` si ya están dados de alta en la
  instancia de destino antes de linkearlos; si no existen como webservice (solo como SP), darlos de
  alta con `crear_webservice_desde_procedure` antes de escribir el evento que los invoca.
- **[Riesgo]** `PROC_LIST_PADRON_COBRANZA` requiere tener compilada en la base de destino la versión
  con el campo `PERIODOS` agregado → **Mitigación**: verificar antes de dar el reporte por probado
  (ver `proposal.md - Impact`); si no está, es un prerequisito de despliegue externo a este change,
  no algo que este change deba resolver.
- **[Riesgo]** El código de referencia asume un elemento `#spinner` ya presente en el shell del
  formulario → **Mitigación**: confirmar en apply si el layout base del formulario ya lo provee (es
  un patrón común en otras pantallas); si no, agregarlo como parte de la tarea de creación de
  controles.

## Open Questions

- Confirmar en la fase de apply si `genfiltro`, `InsertTablaTempFiltro` y `GENERAR_CUOTAS_PER_GRAL`
  ya están dados de alta como webservices en la instancia de destino, o si hace falta darlos de alta
  primero (idempotente vía `crear_webservice_desde_procedure`, no cambia el enfoque ni las specs).

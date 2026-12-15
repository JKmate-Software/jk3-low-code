## Context

El panel `COLLAPSE_FILTROS` de `abm/misTareas` ya tiene varios combos (`Prioridad`, `Desarrollador
responsable`, `Desarrollador`, `Estado`, `Tipo`, `Empresa`) implementados como controles tipo 17
(ajax-search) con un `DATASET` SQL inline en `form.json`, no con un webservice/browser propio. El
formulario además ya tiene un control análogo para Proceso Sistema (`selProcesoSistemaTarea`, dentro
del modal "Agregar tarea"), cuyo `DATASET` apunta a `PROC_GET_PROCESO_SISTEMA_TODOS`.

El listado del tablero se recarga vía el webservice `GET_ASIGNACION_DESARROLLADORES`
(`recargarTareas()` en `170421183-FORM_SCRIPTS.js`), que envuelve el procedure homónimo. Ese
procedure ya devuelve `COD_PROCESO_SISTEMA`/`PROCESO` por fila, pero no acepta ningún parámetro de
entrada para filtrar por proceso sistema — ver proposal.md "Impact" para el detalle de consumidores
afectados.

## Goals / Non-Goals

**Goals:**
- Agregar el combo "Proceso Sistema" al panel de filtros reusando el mismo patrón ya establecido
  (control tipo 17 + DATASET inline), sin introducir un webservice/browser nuevo.
- Extender `GET_ASIGNACION_DESARROLLADORES` (procedure + webservice) con un parámetro de entrada
  opcional para filtrar por `COD_PROCESO_SISTEMA`, preservando el comportamiento actual para todo
  llamador que no lo envíe.
- Hacer que `BTN_LIMPIAR_FILTROS` también vacíe `barraBusquedaMisTareas` y dispare su refiltrado en
  cliente.

**Non-Goals:**
- No se toca el procedure `PROC_GET_PROCESO_SISTEMA_TODOS` ni la tabla `PROCESOS_SISTEMAS` — se
  reutilizan tal cual.
- No se modifica ningún otro formulario consumidor de `GET_ASIGNACION_DESARROLLADORES`
  (`abm/agendaEventoTickets`, `abm/control_horarios_desarrolladores`, `abm/detalleTicketInterno`):
  el parámetro nuevo se agrega al final de la firma y es opcional, así que sus llamadas actuales
  (que no lo envían) deben seguir funcionando sin cambios.
- No se cambia el comportamiento de búsqueda en tiempo real en sí (qué campos cubre, cómo filtra),
  solo que `BTN_LIMPIAR_FILTROS` también la vacíe.

## Decisions

**Combo de Proceso Sistema: DATASET inline, no webservice/browser nuevo.** Todos los combos
existentes de `COLLAPSE_FILTROS` usan control tipo 17 con `DATASET` SQL embebido en el propio
`form.json` (no un browser ni un webservice separado), y el formulario ya tiene exactamente ese
patrón resuelto para Proceso Sistema en `selProcesoSistemaTarea`
(`DATASET` → `SELECT COD_PROCESO_SISTEMA, PROCESO FROM PROC_GET_PROCESO_SISTEMA_TODOS`). Reusar el
mismo query evita crear un objeto de BD nuevo y mantiene consistencia visual/funcional con el resto
del panel. Alternativa descartada: crear un browser dedicado — métodos de más sin necesidad, cuando
el patrón ya resuelto por el propio formulario alcanza.

**Parámetro nuevo en `GET_ASIGNACION_DESARROLLADORES`: nullable y al final de la firma.** Se agrega
`IN_COD_PROCESO_SISTEMA INTEGER` tanto al procedure como al `@IN_COD_PROCESO_SISTEMA` del webservice,
con la misma condición `(:IN_COD_PROCESO_SISTEMA IS NULL OR A.COD_PROCESO_SISTEMA =
:IN_COD_PROCESO_SISTEMA)` que ya usan el resto de los filtros opcionales (`IN_COD_EMPRESA`,
`IN_COD_TIPO_ASIGNACION_JK3`, etc.). Ubicarlo al final de la lista de parámetros, no intercalado,
para no alterar el orden posicional que ya dependen los tres consumidores existentes. Alternativa
descartada: crear un procedure/webservice separado solo para `abm/misTareas` — duplicaría la
consulta completa (incluye joins y subconsultas pesadas) sin necesidad, cuando alcanza con sumar un
filtro opcional más al ya existente.

**`BTN_LIMPIAR_FILTROS`: limpiar `barraBusquedaMisTareas` igual que al resto de los filtros.** El
handler ya sigue el patrón "vaciar input + vaciar variable de estado + `recargarTareas()`" para cada
filtro; se agrega la misma vuelta para la barra de búsqueda (`$('#barraBusquedaMisTareas').val('')`
+ `filtrarTareasKanban('')`, la misma función que ya dispara el handler `input` de
`.barraBusquedaKanban`), sin necesidad de tocar `actualizarContadorFiltrosTareas()` porque la barra
de búsqueda ya está fuera de ese contador (ver `misTareas/busqueda-tiempo-real-tareas`, "no está
conectada ... ni al contador de filtros activos" — eso no cambia con este fix).

## Risks / Trade-offs

- [Riesgo] Agregar un parámetro de entrada a `GET_ASIGNACION_DESARROLLADORES` es, por catálogo de
  riesgo de este repo, ALTO para cualquier consumidor existente, incluso siendo nullable y agregado
  al final → Mitigación: no se reordena ningún parámetro existente y los tres consumidores
  (`abm/agendaEventoTickets`, `abm/control_horarios_desarrolladores`, `abm/detalleTicketInterno`) ya
  omiten varios de los parámetros opcionales actuales sin problema (pasan solo un subconjunto), así
  que seguir sin enviar el nuevo preserva su comportamiento. Igual queda como ALTO en el proposal
  para que el desarrollador lo revise antes de aplicar el script.
- [Riesgo] El script de `ALTER PROCEDURE` no se puede ejecutar directo (regla dura del repo) →
  Mitigación: se escribe en `db-scripts/misTareas/pendientes/` y se espera confirmación explícita
  antes de aplicarlo; `tasks.md` lo deja como paso bloqueante previo a actualizar el webservice.
- [Trade-off] Reusar `GET_ASIGNACION_DESARROLLADORES` en vez de crear un procedure dedicado acopla un
  poco más ese procedure ya grande a un filtro más, pero evita duplicar una consulta con varias
  subconsultas correlacionadas — se prioriza no duplicar lógica sobre aislar el cambio.

## Migration Plan

1. Escribir el script `ALTER PROCEDURE` en `db-scripts/misTareas/pendientes/` y esperar confirmación
   del desarrollador para aplicarlo (y moverlo a `aplicados/` con prefijo de fecha).
2. Una vez aplicado, actualizar el webservice `GET_ASIGNACION_DESARROLLADORES` (`modificar_webservice`
   + `agregar_parametro_webservice`) para sumar `@IN_COD_PROCESO_SISTEMA`.
3. Agregar el control combo nuevo en `COLLAPSE_FILTROS` (`crear_control`, tipo 17, mismo `DATASET`
   que `selProcesoSistemaTarea`) y cablearlo en `FORM_SCRIPTS.js` (variable de filtro, armado del
   request a `recargarTareas()`, contador de filtros activos, URL de filtros).
4. Editar directamente `170421183-170422532-BTN_LIMPIAR_FILTROS_CLICK.js` (evento ya existente) para
   sumar la limpieza del combo nuevo y de `barraBusquedaMisTareas`.
5. Compilar con `compilar_y_previsualizar` y verificar `form.html`/`form.json` con una lectura fresca
   antes de dar el change por aplicado.

No aplica rollback más allá de revertir el script de BD (queda documentado en `aplicados/` con su
fecha) y deshacer los cambios de `form.json`/eventos vía las mismas tools MCP.

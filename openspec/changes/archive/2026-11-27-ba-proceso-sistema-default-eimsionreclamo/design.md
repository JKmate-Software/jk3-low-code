## Context

Ver `proposal.md` - Why. El control afectado es `COD_PROCESO_SISTEMA` (`COD_PROCESO_SISTEMA_CONTROL`
1704256, `COD_TIPO_CONTROL` 17 — select buscable "JKSEARCH") en `abm/emisionreclamo`. Su `DATASET`
es `SELECT P.COD_PROCESO_SISTEMA, P.NOMBRE FROM PROCESOS_SISTEMAS P` (sin filtro ni `ORDER BY`
explícito en el DATASET).

Se revisó el JS de eventos ya existentes del formulario
(`eventos/170421171-FORM_ONLOAD.js`, `eventos/170421171-FORM_SCRIPTS.js`) y ninguno asigna
explícitamente un valor a `#COD_PROCESO_SISTEMA`/`#COD_PROCESO_SISTEMA_JKSEARCH` — el único punto
donde el formulario lee ese campo es `obtenerparamentrada()`, que hace
`leerEnteroCampo("#COD_PROCESO_SISTEMA")` al armar los parámetros de guardado. Tampoco hay ninguna
propiedad de "valor por defecto" declarada en `form.json` para ese control. La skill
`convenciones-jkmate:jk3-javascript-conventions` no documenta un comportamiento conocido de
auto-selección para `COD_TIPO_CONTROL 17` — no hay una causa raíz confirmada todavía por fuera del
código de este formulario puntual.

Se confirmó además que `abm/detalleTicketInterno` NO introduce su propia asignación: su
`FORM_ONLOAD.js` solo llama `JKSelectInstances['select-proceso-sistema'].selectItem(...)` si
`datos.COD_PROCESO_SISTEMA` ya viene con valor desde el backend (`PROC_GET_INFO_TICKET_PORTAL`) —
consistente con la spec ya archivada `detalle_ticket_interno/proceso-sistema-editable-modal-informacion`.
Esto acota el problema exclusivamente a `emisionreclamo`.

## Goals / Non-Goals

**Goals:**
- Confirmar, durante la implementación, el mecanismo exacto por el cual `COD_PROCESO_SISTEMA` queda
  con un valor al cargar `abm/emisionreclamo` sin que el usuario lo haya tocado.
- Corregir ese mecanismo para que el control quede sin selección inicial.

**Non-Goals:**
- No se rediseña el componente "select buscable" (`COD_TIPO_CONTROL 17`) a nivel de plataforma — si
  la causa resulta ser genérica del tipo de control (y no algo propio de este formulario), el fix se
  acota igual a este control puntual (ej. agregando una opción vacía al dataset o forzando
  `.val("").trigger("change")` en el `onLoad`), no se toca el componente para otros formularios que
  lo usen.
- No se migra el control a `SELECT AJAX` (convención vigente para selects nuevos) como parte de este
  change — está fuera de alcance tocar el tipo de control salvo que sea estrictamente necesario para
  el fix.

## Decisions

- **Diagnóstico en dos pasos durante `apply`**: primero inspeccionar en el navegador (o con
  `obtener_estado_formulario`/lectura de `form.html`) el markup real que genera el control tipo 17
  para confirmar si el primer `<option>` del dataset queda seleccionado por comportamiento default
  del `<select>`/plugin de búsqueda (JKSEARCH/select2), o si hay algún script de plantilla a nivel
  de plataforma (fuera de `eventos/` de este formulario) que precarga el primer resultado. Recién con
  esa confirmación elegir entre:
  - (a) agregar una fila vacía inicial al `DATASET` del control (ej.
    `SELECT NULL, '' FROM RDB$DATABASE UNION SELECT P.COD_PROCESO_SISTEMA, P.NOMBRE FROM PROCESOS_SISTEMAS P`,
    patrón ya usado en el propio formulario para `TIPO_SISTEMA`), si el problema es que el select
    siempre terminar mostrando seleccionada su primera fila; o
  - (b) limpiar explícitamente el valor del control en `FORM_ONLOAD` (`$("#COD_PROCESO_SISTEMA_JKSEARCH").val("").trigger("change")`
    o el método equivalente de la instancia JKSEARCH, si existe uno análogo a
    `JKSelectInstances[...].selectItem(...)` usado en `detalleTicketInterno`), si el problema es una
    inicialización que corre después de cargar el dataset.
  - Se prioriza (a) si aplica, porque es consistente con el patrón ya usado para `TIPO_SISTEMA` en
    este mismo formulario (fila `''`/"Seleccionar Item" como primera opción del dataset).
- **No tocar `PROC_INSERT_MENSAJE_RECLAMO_JK3`**: el procedure ya inserta lo que reciba en
  `COD_PROCESO_SISTEMA` (incluido `NULL`), así que una vez que el control deje de traer un valor
  fantasma, el insert queda correcto sin cambios de SP.

## Risks / Trade-offs

- [Riesgo] La causa raíz podría no ser ninguna de las dos hipótesis de arriba (por ejemplo, un
  comportamiento de plataforma fuera del alcance de este formulario) → Mitigación: si la
  investigación inicial de `apply` no encuentra la causa dentro de `emisionreclamo`, parar y
  preguntarle al desarrollador antes de tocar código compartido de plataforma (regla general de
  exploración acotada del repo).
- [Riesgo] Agregar una fila vacía al `DATASET` (opción a) podría alterar el orden/comportamiento de
  búsqueda del select buscable para usuarios que SI completan el campo → Mitigación: validar
  manualmente en el formulario compilado que la búsqueda y selección de un proceso real siguen
  funcionando igual después del cambio (criterio de aceptación ya cubre este caso).

## Open Questions

(ninguna — la única incógnita real, el mecanismo exacto de la auto-selección, se resuelve como
parte del propio trabajo de implementación, sin que eso cambie el alcance, el comportamiento
esperado ni los criterios de aceptación ya definidos en proposal.md/specs)

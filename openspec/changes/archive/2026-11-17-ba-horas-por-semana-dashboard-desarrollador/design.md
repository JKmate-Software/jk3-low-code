## Context

El panel "Horas por semana" de `abm/dashboardDetallexDesarrollador` (ver proposal.md - Why) hoy
arma su gráfico con dos arrays JS hardcodeados de 8 posiciones. No existe ningún procedure ni
webservice que calcule horas reales de agenda por semana/desarrollador — hay que crearlos desde
cero. El formulario ya tiene `COMBO_DESARROLLADOR` (COD_TIPO_CONTROL 17) resuelto, pero no hay
certeza todavía de cuál es la tabla real de "agenda" de tickets/tareas (ver Fuera de alcance en
proposal.md) — esto se investiga recién al implementar (tasks.md), no se resuelve en este diseño.

## Goals / Non-Goals

**Goals:**
- Definir el contrato del procedure/webservice nuevo (naming, parámetros, forma de la respuesta)
  siguiendo `firebird-conventions` y `jk3-javascript-conventions`, para que la tarea de
  implementación tenga un objetivo claro sin tener que re-decidir esto sobre la marcha.
- Dejar explícito qué parte de la lógica de "semana actual en negrita" y "refresco al cambiar
  `COMBO_DESARROLLADOR`" vive en el JS existente vs. qué requiere tocar el procedure.

**Non-Goals:**
- No se decide en este diseño cuál es la tabla/esquema exacto de la agenda — eso lo confirma el
  desarrollador durante la implementación (tasks.md lo deja como paso explícito).
- No se rediseña el resto del dashboard ni su combo de desarrollador.

## Decisions

### Naming y forma del procedure nuevo
- **Nombre**: `PROC_LIST_HORAS_AGENDA_SEM` (26 caracteres, bajo el límite de 31) — prefijo
  `PROC_LIST_` porque devuelve un listado (una fila por semana), no un valor único
  (`PROC_GET_` no aplica) ni una validación.
- **Parámetros de entrada**: `P_COD_USUARIO INTEGER` (filtro obligatorio) y `P_CANT_SEMANAS
  INTEGER` (cantidad de semanas hacia atrás a devolver; el formulario hoy usa 8).
  - **Actualizado durante la implementación**: el parámetro original de este diseño era
    `P_COD_DESARROLLADOR INTEGER`. Se cambió a `P_COD_USUARIO` porque, en paralelo a esta
    implementación, `COMBO_DESARROLLADOR` y `PROC_GET_RESUMEN_DASH_X_DES` (mismo formulario)
    pasaron a trabajar en el dominio `COD_USUARIO` en vez de `COD_DESARROLLADOR` — se sigue el
    mismo criterio para no introducir una segunda convención dentro del mismo panel/formulario.
    El filtro queda directo contra `EVENTOS.COD_USUARIO_CREADOR`, sin el lookup intermedio a
    `USUARIOS.COD_DESARROLLADOR` que tenía la versión original.
- **Salida**: una fila por semana, con `SEMANA_INICIO DATE` (lunes de esa semana, para que el JS
  arme la etiqueta y decida cuál es "la actual" comparando contra la semana de `CURRENT_DATE`),
  `HORAS_ATENCION_TICKETS DECIMAL(18,3)` y `HORAS_TAREAS_BACKLOG DECIMAL(18,3)`.
- **Contrato RESULTADO/MENSAJE_ERROR**: dado que la app externa invoca este SP directamente (vía
  el webservice nuevo), aplica el contrato estándar. Al ser un listado, `RESULTADO`/
  `MENSAJE_ERROR` se agregan como columnas repetidas en cada fila devuelta (mismo patrón que
  otros `PROC_LIST_*` de listados de este repo que exponen error por fila), en vez de intentar un
  valor de retorno único fuera de las filas.
  - **Alternativa descartada**: un SP de dos pasos (uno que valida y devuelve
    RESULTADO/MENSAJE_ERROR de una sola fila, y un segundo que lista) — se descarta por duplicar
    el roundtrip al webservice sin necesidad, dado que el filtro de desarrollador es la única
    validación de entrada.

### Dónde vive la lógica de "semana actual en negrita"
- La detección de cuál `SEMANA_INICIO` corresponde a la semana en curso se hace en el SP
  (devolviendo fechas absolutas), pero la decisión visual de qué fila mostrar en negrita en el
  eje X queda en `iniciarGraficoHorasPorSemana()` (JS), comparando cada `SEMANA_INICIO` contra la
  semana de `CURRENT_DATE` recibida en la misma respuesta o calculada en el cliente con la fecha
  de hoy. Se prefiere esto a que el SP devuelva un flag `ES_SEMANA_ACTUAL` porque es lógica de
  presentación, no de datos — evita acoplar el contrato del webservice a un detalle de Chart.js.

### Refresco al cambiar `COMBO_DESARROLLADOR`
- Se reutiliza el evento de "change" del combo si ya dispara refrescos de otros paneles (a
  confirmar en tasks.md, no asumido aquí); si no existe o no es reutilizable sin duplicar lógica,
  se agrega un listener dedicado solo para este panel. Cualquiera de las dos opciones respeta el
  mismo contrato de llamada a `iniciarGraficoHorasPorSemana()` con el `COD_DESARROLLADOR` nuevo.

## Risks / Trade-offs

- [Riesgo] La tabla real de "agenda" de tickets/tareas no está confirmada — si el cálculo de
  horas termina requiriendo un join costoso o una tabla sin índice por fecha/desarrollador, el
  procedure puede ser lento. → Mitigación: confirmar el esquema con el desarrollador antes de
  escribir el SQL (tasks.md lo deja como paso explícito) y usar operaciones set-based, nunca
  cursores, siguiendo `firebird-conventions`.
- [Riesgo] Si `COMBO_DESARROLLADOR` no tiene todavía un evento de "change" reutilizable, agregar
  uno nuevo podría pisar lógica de otro panel si no se revisa primero el JS completo del
  formulario. → Mitigación: leer `eventos/170771187-FORM_SCRIPTS.js` completo antes de decidir
  dónde enganchar el refresco (tasks.md).

## Open Questions

(ninguna — las dos incertidumbres identificadas, esquema de agenda y evento de refresco del
combo, se resuelven como pasos explícitos de tasks.md, no quedan abiertas para después)

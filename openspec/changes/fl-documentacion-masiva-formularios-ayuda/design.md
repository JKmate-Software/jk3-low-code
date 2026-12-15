## Context

Ver `proposal.md` - Why. El punto de partida técnico es: `AYUDAS_ASISTIDAS_JK3` es la fuente de
verdad del universo a documentar (un registro por formulario con ayuda asistida cargada), y
`jkmate-document-form-ayuda` ya sabe convertir un `codProceso` puntual en dos artículos de HelpDesk
(usuario + técnico) publicados en Borrador vía `importar_articulo_helpdesk`. Lo que falta es la capa
de orquestación entre "un formulario" y "los ~800", que sobreviva al corte de una conversación.

El sistema tiene ~1500 formularios/procesos en total; el universo de este change es estrictamente el
subconjunto (~800) con registro en `AYUDAS_ASISTIDAS_JK3` — nunca el total. Los ~700 restantes sin
ayuda asistida cargada son un problema aparte, no contemplado acá.

## Goals / Non-Goals

**Goals:**
- Un archivo de seguimiento en `docs/` que cualquier conversación nueva pueda leer para saber
  exactamente qué falta, sin depender de memoria de conversación ni de recorrer HelpDesk a mano.
- Un procedimiento de lote mecánico: mismo criterio de selección, misma forma de actualizar, sin
  importar qué agente/conversación lo ejecute.
- Tolerancia a corte a mitad de lote sin trabajo perdido ni duplicado.

**Non-Goals:**
- No se define el tamaño óptimo de lote (cuántos formularios por conversación) — queda a criterio de
  quien ejecuta cada lote, según el presupuesto de contexto disponible ese día (ver Open Questions).
- No se automatiza la ejecución de lotes (cron/agente autónomo) — cada lote lo dispara el
  desarrollador explícitamente.
- No se toca el comportamiento interno de `jkmate-document-form-ayuda` (ya resuelve la generación y
  publicación por formulario).
- No releva, detecta ni gestiona de ninguna forma los formularios sin ayuda asistida cargada (~700 de
  los ~1500 totales del sistema) — carecer de ayuda asistida es un problema distinto, fuera de este
  change.

## Decisions

**Formato del seguimiento: CSV, no Markdown table.**
Con ~800 filas, una tabla Markdown es costosa de actualizar de forma confiable por un agente (editar
una fila puntual en medio de una tabla grande invita a errores de alineación) y de diffear en git. Un
CSV (`cod_proceso,nombre_formulario,estado,fecha_actualizacion,notas`) permite actualizar una fila con
una operación puntual y sigue siendo legible/greppable. Alternativa descartada: una fila Markdown por
formulario — mismo contenido, peor ergonomía de edición a esta escala.

**Ubicación: `docs/documentacion-ayuda-masiva/`.**
Por `CLAUDE.md` (sección Documentación), ninguna nota/documento de proceso va suelta en la raíz.
Se crean dos archivos:
- `docs/documentacion-ayuda-masiva/seguimiento.csv`: el estado por `codProceso`.
- `docs/documentacion-ayuda-masiva/README.md`: el procedimiento de lote en sí (cómo relevar el
  universo, cómo elegir el próximo lote, cómo invocar `jkmate-document-form-ayuda`, cómo actualizar
  el CSV), para que una conversación nueva no dependa de recordar este `design.md`.

**Estados: `pendiente` / `hecho` / `ya_existia` (sin estado intermedio "en progreso" persistido).**
Como la actualización es por formulario individual (no por lote) y cada invocación de
`jkmate-document-form-ayuda` es atómica en la práctica (genera y publica los dos artículos de un
`codProceso` en un solo tramo de la conversación), no hace falta un estado transitorio: un formulario
pasa de `pendiente` a `hecho` (o a `ya_existia` en el relevamiento inicial) sin persistir un estado a
medio camino.

**Detección de preexistentes: búsqueda automática en HelpDesk + lista conocida del desarrollador, no
una sola fuente.**
La búsqueda automática (por título/proceso vía el MCP de documentación) puede tener falsos negativos
si el título del artículo existente no matchea el nombre esperado del formulario. Por eso el
relevamiento inicial combina esa búsqueda con cualquier lista que el desarrollador pueda dar a mano
de memoria (hasta ~20 casos, según el pedido original) — ambas fuentes marcan `ya_existia`, ninguna
reemplaza a la otra.

## Risks / Trade-offs

- [Dos conversaciones corriendo lotes en paralelo pisan el CSV entre sí] → Mitigación: el README deja
  explícito que este trabajo es secuencial (un lote a la vez); no se diseña locking porque el flujo
  esperado ya es un desarrollador delegando de a una conversación por vez.
- [Falso negativo en la detección automática de preexistentes] → Mitigación: combinar con la lista
  conocida del desarrollador (ver Decisions); si de todos modos se re-genera un artículo que ya
  existía, `jkmate-document-form-ayuda` publica en Borrador con confirmación explícita antes de
  escribir, así que hay un punto de corte humano antes de pisar contenido real.
- [Se pierde la actualización de una fila si la conversación se corta justo durante la escritura del
  CSV] → Mitigación: la tarea de actualizar el seguimiento va inmediatamente después de terminar cada
  formulario (no al final del lote) — la ventana de exposición es un solo formulario, no un lote
  entero.

## Open Questions

- Tamaño de lote por conversación: no se fija un número — queda documentado en el README como "a
  criterio del desarrollador/agente según contexto disponible", y puede ajustarse con la experiencia
  de los primeros lotes sin tocar specs ni el formato del seguimiento.

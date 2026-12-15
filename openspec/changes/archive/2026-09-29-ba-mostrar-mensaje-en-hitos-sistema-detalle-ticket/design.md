## Context

Ver `proposal.md` - Why. Ambos formularios (`abm/detalleTicket`, `abm/detalleTicketInterno`)
consumen el mismo webservice `PROC_GET_HITOS_TICKET_PORTAL` y arman su timeline de hitos en su
propio evento `FORM_SCRIPTS`, cada uno con su propia función de renderizado (probablemente
duplicada/similar entre ambos formularios, como es el patrón habitual en JK3 -- no hay código
compartido entre formularios). No se conoce todavía el nombre exacto de esa función ni el HTML
puntual que arma cada uno, porque ninguno de los dos formularios está checkeado en este workspace;
eso se resuelve al tomar el formulario en la fase de apply.

## Goals / Non-Goals

**Goals:**
- Mostrar el mensaje original (`MENSAJE_EDITADO` si no está vacío, si no `MENSAJE`) junto al hito de
  sistema, en ambas vistas, sin tocar el SP ni el webservice.
- Mantener sin cambios el renderizado actual del hito de sistema (`TEXTO_HITO`) y de las filas que
  no son hito de sistema (mensajes normales, comportamiento ya correcto).

**Non-Goals:**
- No se rediseña el timeline completo ni se unifica la función de renderizado entre las dos vistas
  (cliente/admin) -- quedan como implementaciones independientes, igual que hoy.
- No se decide en esta propuesta si conviene extraer una función común entre ambos formularios;
  eso sería un refactor fuera de alcance de este bug puntual.

## Decisions

- **Dónde mostrar el mensaje**: como un bloque adicional debajo/junto al bloque del hito de sistema
  dentro del mismo item del timeline (misma fila de datos), no como un item de timeline separado --
  porque ambos (hito y mensaje) corresponden a la misma fila/evento de `DET_RECLAMOS_CLIENTES` +
  `MENSAJES_CLIENTES`, y separar en dos items distintos requeriría reordenar/duplicar la fila, algo
  que el SP no soporta hoy (una sola fila de salida por fila de origen).
- **Condición para mostrar el mensaje**: solo si `MENSAJE_EDITADO`/`MENSAJE` tiene contenido no
  vacío tras sacar tags HTML/espacios -- evita bloques vacíos cuando el hito de sistema no tuvo
  mensaje de usuario asociado (ver spec, escenario "Hito de sistema sin mensaje asociado").
- **Sin cambio de contrato**: se descarta modificar el SP/webservice porque el dato ya viaja en la
  respuesta actual (confirmado con el ejemplo del ticket #74783) -- cualquier cambio de firma
  ampliaría innecesariamente el radio de impacto (ver Impact en proposal.md) sin necesidad.

## Risks / Trade-offs

- [Riesgo] La función de renderizado real en cada formulario puede tener una estructura distinta a
  la asumida acá (por no estar checkeados los formularios al momento de proponer) → Mitigación: la
  implementación en la fase de apply debe primero leer el evento real con `obtener_estado_formulario`
  antes de escribir el cambio, y ajustar el punto de inserción del bloque de mensaje al patrón HTML
  ya existente en cada formulario en vez de asumir el de este documento.
- [Riesgo] Duplicar la misma lógica de "mostrar mensaje si no está vacío" en dos formularios sin
  código compartido puede generar que a futuro se corrija en uno y no en el otro → Mitigación: no
  hay mecanismo de código compartido entre formularios JK3 hoy; se acepta el trade-off siguiendo el
  patrón existente del proyecto (cada formulario resuelve su propio JS de evento).

## Migration Plan

No aplica -- cambio de solo lectura/renderizado sobre datos ya existentes, sin migración de datos
ni rollout gradual. Rollback es revertir el `.js` del evento al contenido anterior si hiciera falta.

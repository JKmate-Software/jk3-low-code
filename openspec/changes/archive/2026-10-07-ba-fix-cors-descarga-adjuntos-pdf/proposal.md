**Tarea JKmate:** #6241 -- Fix CORS en descarga de adjuntos PDF (abm/detalleTicketInterno y abm/detalleTicket)

## Why

**Diagnóstico original (al abrir este change) — INVALIDADO, ver abajo:** se creía que en
producción (`ticket.jakemate.net`), la descarga de adjuntos PDF en `abm/detalleTicketInterno` y
`abm/detalleTicket` fallaba por un bloqueo de CORS porque el servidor de adjuntos
(`https://ticket.jakemate.net:19089/api/Files/attachments/ticket/...`) no mandaba el header
`Access-Control-Allow-Origin` para el origen del frontend (`https://ticket.jakemate.net:19080`).

**Root cause real (confirmado durante la implementación, 2026-10-07):** el servidor de adjuntos de
producción **sí manda** `Access-Control-Allow-Origin: *`, tanto en el preflight `OPTIONS` como en
el `GET` real de un adjunto existente (probado contra el ticket #74920) — ver evidencia cruda en
`tasks.md`, tarea 1.1. El error de consola que reporta el desarrollador (`Access to fetch ... has
been blocked by CORS policy: No 'Access-Control-Allow-Origin' header is present...`) desaparece al
repetir la prueba con la caché del navegador deshabilitada. La causa real es que el navegador tenía
cacheada una respuesta vieja de ese mismo recurso (de antes de que el servidor tuviera el header
configurado, o cacheada por otra vía como "Abrir"/navegación directa) y el `fetch` de
`descargarArchivo` la reusa sin revalidar contra el servidor. No es una diferencia de
infraestructura entre instancias — es un problema de caché del lado del cliente.

La función `descargarArchivo` (agregada por el change `ba-adjuntos-descargar-pdf-docx`, archivado
2026-10-06) ya implementa el mecanismo que el requirement vigente de
`detalle_ticket_interno/acciones-adjuntos-pdf-docx` y `detalle_ticket/acciones-adjuntos-pdf-docx`
describe (`fetch` + `Blob` + `URL.createObjectURL`), bajo la premisa de que "el servidor de
adjuntos permite CORS abierto" — premisa que sí se cumple en producción, solo que el `fetch` no
fuerza bypass de caché y puede servir una respuesta vieja sin el header.

## What Changes

- **Ningún cambio de infraestructura ni de código en este change.** Se descartó el pedido al
  equipo de infraestructura (el header ya está) y se decidió explícitamente (confirmado por el
  desarrollador) no tocar el JS de `descargarArchivo` para forzar bypass de caché
  (`cache: 'no-store'` u otro mecanismo) — queda documentado como causa raíz conocida, pero fuera
  de alcance de este change.
- Se documenta el hallazgo completo (diagnóstico original, evidencia de red, root cause real) en
  `tasks.md` para que quede trazable si el síntoma reaparece.

## Capabilities

Sin cambios de comportamiento a nivel de specs: el código ya cumple el requirement vigente
(`fetch`+`Blob`), la falla es de configuración del servidor de adjuntos de producción, fuera del
alcance de este repo. Change marcado `skip_specs: true` en `.openspec.yaml`.

### New Capabilities

(ninguna)

### Modified Capabilities

(ninguna)

## Impact

- **Código/formulario afectado:** ninguno. `abm/detalleTicketInterno` (`170421176`) y
  `abm/detalleTicket` (`170421168`) no requieren cambios — su `descargarArchivo` ya implementa el
  mecanismo correcto.
- **Tools MCP:** ninguna — no hay cambio estructural ni de evento.
- **Cambios de BD:** sin cambios de esquema.
- **Dependencias nuevas:** ninguna.
- **Infraestructura:** ninguna acción pendiente — el servidor de adjuntos de producción
  (`ticket.jakemate.net:19089`) ya manda `Access-Control-Allow-Origin: *` para el origen
  `https://ticket.jakemate.net:19080` en `/api/Files/attachments/ticket/*`. No se le pidió nada al
  equipo que lo administra.
- **Conocido y aceptado como fuera de alcance:** el `fetch` de `descargarArchivo` puede servir una
  respuesta vieja cacheada por el navegador (de antes de tener el header, o cacheada por otra vía)
  y seguir fallando para un usuario puntual hasta que limpie la caché o el navegador revalide. El
  desarrollador confirmó explícitamente no agregar bypass de caché (`cache: 'no-store'`) en este
  change.

## 1. Confirmar el diagnóstico contra producción

- [x] 1.1 Correr una petición `OPTIONS`/`GET` real (`curl -i` o `Invoke-WebRequest`) contra
      `https://ticket.jakemate.net:19089/api/Files/attachments/ticket/<archivo>` con el header
      `Origin: https://ticket.jakemate.net:19080` y verificar si la respuesta trae o no
      `Access-Control-Allow-Origin`. Verificación: adjuntar la respuesta cruda (headers) a este
      change o a la tarea #6241, confirmando ausencia/presencia del header.

      **Resultado (2026-10-07, probado con `test.pdf`, archivo inexistente → 404):**
      ```
      GET /api/Files/attachments/ticket/test.pdf HTTP/1.1
      Origin: https://ticket.jakemate.net:19080
      ---
      HTTP/1.1 404 Not Found
      Access-Control-Allow-Origin: *
      Server: Microsoft-IIS/10.0
      X-Powered-By: ASP.NET

      OPTIONS /api/Files/attachments/ticket/test.pdf HTTP/1.1
      Origin: https://ticket.jakemate.net:19080
      Access-Control-Request-Method: GET
      ---
      HTTP/1.1 204 No Content
      Access-Control-Allow-Origin: *
      Access-Control-Allow-Methods: GET
      Server: Microsoft-IIS/10.0
      X-Powered-By: ASP.NET
      ```
      **El header `Access-Control-Allow-Origin: *` YA está presente**, tanto en el preflight
      `OPTIONS` como en el `GET` (probado contra un archivo inexistente, 404). Esto contradice la
      premisa del proposal de que el servidor de adjuntos de producción no manda el header.
      **Confirmado contra un adjunto real (ticket #74920 en producción, provisto por el
      desarrollador):**
      ```
      GET /api/Files/attachments/ticket/D9181E4E5A0EC643B5C9356969400111.pdf HTTP/1.1
      Origin: https://ticket.jakemate.net:19080
      ---
      HTTP/1.1 200 OK
      Access-Control-Allow-Origin: *
      Content-Type: application/pdf
      Content-Length: 142786
      Server: Microsoft-IIS/10.0
      X-Powered-By: ASP.NET
      ```
      El `GET` real de un PDF existente (200, no un 404 sintético) **también** trae
      `Access-Control-Allow-Origin: *`. Diagnóstico de la tarea 1.1 CERRADO: el servidor de
      adjuntos de producción ya manda el header para este origen, hoy 2026-10-07. La premisa del
      proposal (servidor sin CORS) no se sostiene al momento de esta prueba — o ya fue corregida
      por el equipo de infraestructura antes de esta sesión, o el diagnóstico original del ticket
      #6241 no era (o dejó de ser) un problema de CORS de servidor.

## 2. Solicitar el cambio de infraestructura

- [x] 2.1 ~~Comunicar al responsable del servidor de adjuntos de producción...~~ **NO APLICA.**
      Descartado tras 3.2: el servidor ya manda `Access-Control-Allow-Origin: *` (confirmado en
      1.1 contra un adjunto real, ticket #74920) — no hay nada que pedirle al equipo de
      infraestructura, el header ya está. No se envió ningún pedido.

## 3. Verificación post-fix

- [x] 3.1 ~~Repetir la petición de 1.1 contra producción tras el cambio de infraestructura~~ **NO
      APLICA** (no hubo cambio de infraestructura que aplicar — ver 2.1). La petición de 1.1 ya
      fue la verificación final: el header está presente ahora mismo, sin que mediara ningún
      cambio de servidor durante este change.
- [x] 3.2 Verificación manual en producción: el desarrollador reprodujo el error real haciendo
      click en "Descargar" sobre el adjunto del ticket #74920 en `abm/detalleTicketInterno`
      (confirmado por consola: `Access to fetch ... has been blocked by CORS policy: No
      'Access-Control-Allow-Origin' header is present...`, pese a que el servidor sí lo manda).
      Al repetir la prueba con la caché del navegador deshabilitada, la descarga funcionó
      correctamente. **Root cause real: no es un problema de CORS de servidor, es una respuesta
      vieja cacheada por el navegador** (de antes de que el servidor tuviera el header, o cacheada
      por otra vía como "Abrir"/navegación directa al mismo recurso) que el `fetch` de
      `descargarArchivo` reusa sin revalidar. El servidor de adjuntos de producción está y estaba
      bien configurado al momento de este change.

      **Decisión del desarrollador (confirmada):** documentar el hallazgo únicamente, sin tocar
      el JS de `descargarArchivo` (no se agrega `cache: 'no-store'` ni similar). El cambio de
      código para forzar bypass de caché queda explícitamente fuera de alcance de este change.

## Testing automatizado (Playwright)

No aplica: este change no modifica el JS de los formularios (`descargarArchivo` ya implementa el
mecanismo correcto, `fetch`+`Blob`, según el requirement vigente de
`detalle_ticket_interno/acciones-adjuntos-pdf-docx` y `detalle_ticket/acciones-adjuntos-pdf-docx`).
La falla es de configuración del servidor de adjuntos de producción, no reproducible en la
instancia de desarrollo donde corre la suite de Playwright — no hay spec nuevo ni actualizado que
agregar.

## Verificación manual

Cubierta en la tarea 3.2 — es el único caso no automatizable, porque depende del estado real del
servidor de adjuntos de producción (`ticket.jakemate.net:19089`), inalcanzable/distinto desde la
instancia de desarrollo.

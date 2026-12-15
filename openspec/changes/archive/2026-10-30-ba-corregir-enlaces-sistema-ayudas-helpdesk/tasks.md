## 1. Corregir enlaces de ayuda en el sidebar

- [x] 1.1 En `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`, dentro de
      `crearListadoTiposReclamosMenu`, reemplazar el `href` hardcodeado
      `http://telemedicina.jakemate.net:19080/abm/helpDesk` (rama `propioLimitado`, línea ~251) por
      `/abm/helpDesk`, y verificar con una lectura del archivo que el reemplazo quedó aplicado.
- [x] 1.2 En el mismo archivo, reemplazar los dos `href` hardcodeados
      `` http://telemedicina.jakemate.net:1908${esAdmin ? "0" : "2"}/abm/helpDesk `` (líneas ~278-279,
      "Guias y ayuda" y "Novedades" del sidebar completo) por `/abm/helpDesk`, eliminando el
      ternario de host/puerto por completo, y verificar con una lectura del archivo que ambos
      reemplazos quedaron aplicados y que no queda ningún `href` con `telemedicina.jakemate.net`
      apuntando al HelpDesk.

## 2. Testing automatizado (Playwright)

- [x] 2.1 No se agrega ni actualiza ningún spec de `playwright/specs/` para este change: es un
      cambio de 3 strings estáticas de `href` sin lógica condicional nueva que verificar end-to-end
      (la navegación a una URL externa con `target="_blank"` no la valida Playwright dentro de este
      repo). La verificación queda cubierta por 2.2 (manual).

## 3. Verificación manual

- [x] 3.1 Abrir el Portal de Tickets como usuario admin/dev (`_usuario.DE_CREAR === 1`) y como
      usuario cliente, hacer click en "Guias y ayuda" y "Novedades" del sidebar, y confirmar que
      ambos abren el HelpDesk sin error (pedir confirmación del desarrollador, preferentemente con
      captura). **Confirmado por el desarrollador: revisión manual OK.**
- [x] 3.2 Si hay un usuario interno tercerizado/externo (`propioLimitado`) disponible para probar,
      repetir la verificación en el sidebar reducido; si no, dejarlo anotado como pendiente de
      verificar en el próximo caso real. **Confirmado por el desarrollador: revisión manual OK.**

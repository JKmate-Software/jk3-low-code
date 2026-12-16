## 1. Plantilla "Portal de Tickets"

- [x] 1.1 Agregar en `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` la regla de scrollbar
      personalizada global (`*::-webkit-scrollbar` y derivados, con `!important`; ancho 10px; pista
      `#f1f3f5` con `border-radius` 4px; thumb `#c7cdd6` con `border-radius` 4px y borde 2px color
      pista; thumb `:hover` `#a4acb8`), siguiendo la convención ya presente en el archivo de comentar
      con un ID de change las reglas de scroll no obvias. La versión scopeada a
      `.scroll-personalizado` (incluso extendida a `.scroll-personalizado *`) no tomaba efecto en el
      navegador real pese a compilar y descartar caché — ver `design.md` ("Risks / Trade-offs") por
      el detalle y la decisión de ir a global + `!important` a pedido del desarrollador.

## 2. Formulario `detalleTicketInterno`

- [x] 2.1 Tomar el formulario `170421176-detalleTicketInterno` vía `jkmate-form-checkout` (no está
      montado en esta instancia).
- [x] 2.2 Con `modificar_control` sobre `CONTROL_FORM_1704234`, actualizar su `TEXTO` quitando el
      bloque `<style>` de scrollbar (`::-webkit-scrollbar` y derivados) y dejando intactas las reglas de
      `.contenedor-texto-mensaje` y el HTML del control. Verificar con `compilar_y_previsualizar`
      (`exitoso: true`) y releyendo en frío el `TEXTO` del control en `form.json` para confirmar que solo
      quedaron las reglas de `.contenedor-texto-mensaje`.

## 3. Verificación visual

- [x] 3.1 Verificación manual: confirmado por el desarrollador en Chrome/Edge (tras hard refresh y
      recompilar) que la regla global + `!important` sí se aplica — con la versión scopeada no se
      veía la scrollbar personalizada en `#ticket-card`.

## 4. Testing automatizado (Playwright)

`detalleTicketInterno` ya está cubierto por el ritual smoke genérico (`playwright/specs/_smoke.spec.js`
vía `playwright/formularios.json`): no requiere un spec nuevo. Ese smoke valida apertura y respuesta de
controles, no el aspecto visual de la scrollbar — la verificación de estilo queda cubierta por la tarea
3.1. Correr `npm test -- -g "detalleTicketInterno"` para confirmar que el formulario sigue abriendo tras
el cambio de `TEXTO` del control.

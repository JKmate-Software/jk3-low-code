## 1. Plantilla "Portal de Tickets"

- [ ] 1.1 Agregar en `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` la regla de scrollbar
      personalizada scopeada a `.scroll-personalizado` (ancho 10px; pista `#f1f3f5` con
      `border-radius` 4px; thumb `#c7cdd6` con `border-radius` 4px y borde 2px color pista; thumb
      `:hover` `#a4acb8`), siguiendo la convención ya presente en el archivo de comentar con un ID de
      change las reglas de scroll no obvias. Verificar releyendo el archivo que la regla quedó scopeada
      (no `::-webkit-scrollbar` global).

## 2. Formulario `detalleTicketInterno`

- [ ] 2.1 Tomar el formulario `170421176-detalleTicketInterno` vía `jkmate-form-checkout` (no está
      montado en esta instancia).
- [ ] 2.2 Con `modificar_control` sobre `CONTROL_FORM_1704234`, actualizar su `TEXTO` quitando el
      bloque `<style>` de scrollbar (`::-webkit-scrollbar` y derivados) y dejando intactas las reglas de
      `.contenedor-texto-mensaje` y el HTML del control. Verificar con `compilar_y_previsualizar`
      (`exitoso: true`) y releyendo en frío el `TEXTO` del control en `form.json` para confirmar que solo
      quedaron las reglas de `.contenedor-texto-mensaje`.

## 3. Verificación visual

- [ ] 3.1 Verificación manual: abrir el formulario `detalleTicketInterno` con
      `abrir_vista_previa_formulario`/`capturar_vista_previa_formulario`, generar contenido suficiente en
      el historial del ticket para que `#ticket-card` tenga scroll, y confirmar con el desarrollador
      (captura) que la scrollbar se ve igual que antes de mover el estilo a la plantilla (ancho, colores
      de pista/thumb y hover).

## 4. Testing automatizado (Playwright)

`detalleTicketInterno` ya está cubierto por el ritual smoke genérico (`playwright/specs/_smoke.spec.js`
vía `playwright/formularios.json`): no requiere un spec nuevo. Ese smoke valida apertura y respuesta de
controles, no el aspecto visual de la scrollbar — la verificación de estilo queda cubierta por la tarea
3.1. Correr `npm test -- -g "detalleTicketInterno"` para confirmar que el formulario sigue abriendo tras
el cambio de `TEXTO` del control.

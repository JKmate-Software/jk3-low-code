## 1. Quitar el widget de reCAPTCHA del login

- [x] 1.1 Usar `modificar_control` sobre el control `mensaje` (`COD_PROCESO_SISTEMA_CONTROL` 170428)
      del formulario `abm/loginAtencionTickets`, actualizando su propiedad `TEXTO` para eliminar el
      bloque `<div ... data-COD_PROCESO_SISTEMA_CONTROL="100011422">...[RECAPTCHA]...</div>` (todo
      el contenedor que incluye el placeholder `[RECAPTCHA]`), conservando intacto el resto del
      `TEXTO` (título de bienvenida, `label#label-error`, bloque `#alert-login-error` y el `<style>`
      asociado).
- [x] 1.2 Ejecutar `compilar_y_previsualizar` sobre `abm/loginAtencionTickets` y confirmar
      `exitoso: true` en la respuesta.
- [x] 1.3 Releer en frío `form.json` y `form.html` (búsqueda puntual del control 170428/170428's
      hijos, no `obtener_estado_formulario` completo) y verificar que ya no aparece `[RECAPTCHA]` ni
      ningún script/`div` de reCAPTCHA, y que el resto del contenido del control sigue presente.

## 2. Testing automatizado (Playwright)

- [x] 2.1 Actualizar o crear `playwright/specs/loginAtencionTickets.spec.js`: cargar
      `abm/loginAtencionTickets` y verificar que no se renderiza ningún elemento de reCAPTCHA (sin
      `iframe`/`div` de `g-recaptcha`, sin script de `google.com/recaptcha`), y que el título de
      bienvenida y el flujo de error de login (credenciales inválidas → mensaje visible en
      `#label-error`/`#alert-login-error`) sigue funcionando igual que antes.

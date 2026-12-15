## 1. Función compartida de repintado del avatar

- [x] 1.1 Agregar `perfilRepintarAvatar(fila)` en `170771190-FORM_SCRIPTS.js`: arma `fondo`
      (`fila.FOTO_USUARIO` si viene con valor, si no `fila.COLOR_PERFIL_JK`) e invoca
      `$('#PERFIL_FOTO_AVATAR_WRAP').html(construirAvatarUsuario(3, fondo, fila.NOMBRE_MOSTRAR))`.
      Verificar leyendo el archivo tras guardarlo que la función quedó declarada en `window.*`
      (mismo patrón que `window.cargarPerfilUsuarioActual` existente).
- [x] 1.2 Guardar en una variable de estado del formulario (ej. `window.perfilUsuarioActual`) el
      resultado de `PROC_GET_PERFIL_USUARIO_ACTUAL` dentro de `cargarPerfilUsuarioActual()`, para
      que `PERFIL_FOTO_CONFIRMAR_CLICK`/`PERFIL_FOTO_SIN_FOTO_CLICK` puedan repintar sin volver a
      invocar el webservice. Verificar que `NOMBRE_MOSTRAR`/`COLOR_PERFIL_JK` queden accesibles
      desde ambos eventos.

## 2. Migrar los 3 flujos a `perfilRepintarAvatar`

- [x] 2.1 Reescribir `cargarPerfilUsuarioActual()` para que, tras recibir la respuesta de
      `PROC_GET_PERFIL_USUARIO_ACTUAL`, llame a `perfilRepintarAvatar(fila)` en vez de togglear
      `PERFIL_FOTO_AVATAR`/`PERFIL_FOTO_AVATAR_INICIALES` manualmente. Verificar releyendo
      `170771190-FORM_SCRIPTS.js` que ya no queda ninguna referencia a esos dos IDs dentro de la
      función.
- [x] 2.2 Actualizar `170771190-170772784-PERFIL_FOTO_CONFIRMAR_CLICK.js`: tras persistir la ruta
      con `PROC_INS_FOTO_PERFIL_USUARIO`, actualizar la variable de estado
      (`window.perfilUsuarioActual.FOTO_USUARIO = rutaNueva`) y llamar a
      `perfilRepintarAvatar(window.perfilUsuarioActual)` en vez de manipular `PERFIL_FOTO_AVATAR`
      directamente. Verificar que el handler ya no referencia `PERFIL_FOTO_AVATAR`/
      `PERFIL_FOTO_AVATAR_INICIALES`.
      Nota: la lógica real vive en `perfilFotoConfirmarYGuardar()` (`170771190-FORM_SCRIPTS.js`),
      invocada por ese `.js` de click.
- [x] 2.3 Actualizar `170771190-170772785-PERFIL_FOTO_SIN_FOTO_CLICK.js`: tras confirmar
      `RESULTADO = 1` de `PROC_DEL_FOTO_PERFIL_USUARIO`, limpiar
      `window.perfilUsuarioActual.FOTO_USUARIO = null` y llamar a
      `perfilRepintarAvatar(window.perfilUsuarioActual)` en vez de manipular los controles de
      imagen/placeholder. Verificar que el flujo de error (`RESULTADO = 0`) sigue sin tocar el
      avatar, como hoy.
      Nota: la lógica real vive en `perfilFotoDejarSinFotoYGuardar()` (`170771190-FORM_SCRIPTS.js`),
      invocada por ese `.js` de click.

## 3. Eliminar controles que quedan obsoletos

- [x] 3.1 **Nota (corrección de design.md tras revisar `form.json` real)**: `PERFIL_FOTO_AVATAR` y
      `PERFIL_FOTO_AVATAR_INICIALES` no existen como controles JK3 independientes — son tags
      `<img>`/`<span>` embebidos en el `TEXTO` (HTML crudo) de un único control HTMLBOX,
      `PERFIL_FOTO_CONTENIDO` (`COD_PROCESO_SISTEMA_CONTROL: 170772779`). No hay nada que eliminar
      con `eliminar_control`. En su lugar, se usó `modificar_control(170771190, 170772779, {TEXTO:
      ...})` para reescribir el `TEXTO` dejando `PERFIL_FOTO_AVATAR_WRAP` vacío (sin esos dos tags
      hijos) — JS lo rellena ahora vía `perfilRepintarAvatar`. De paso, se movió el div
      `perfil-foto-avatar-overlay` (ícono lápiz al hacer hover) a nivel hermano de
      `PERFIL_FOTO_AVATAR_WRAP` (antes era hijo) para que `$('#PERFIL_FOTO_AVATAR_WRAP').html(...)`
      no lo borre en cada repintado — preserva el comportamiento visual existente (Non-Goal de
      `design.md`: "sin cambios de comportamiento visible").
- [x] 3.2 Revisado en `form.json`/`form.html` (tras compilar, ver 4.1): el único lugar que
      referenciaba `PERFIL_FOTO_AVATAR`/`PERFIL_FOTO_AVATAR_INICIALES` era el `TEXTO` de
      `PERFIL_FOTO_CONTENIDO` ya reescrito; no hay otro control/evento/estilo del formulario que
      los referencie.

## 4. Compilación y verificación

- [x] 4.1 Ejecutado `compilar_y_previsualizar` tras la tanda de cambios de la sección 3
      (`exitoso: true`), y releído en frío `form.json`/`form.html` buscando `PERFIL_FOTO_AVATAR`:
      única ocurrencia es `<div id="PERFIL_FOTO_AVATAR_WRAP" class="w-100 h-100"></div>` — los
      controles/tags viejos ya no aparecen.
- [x] 4.2 Verificación manual confirmada por el desarrollador: abrió `perfil_usuario_tickets` y
      confirmó que los 3 flujos (carga inicial sin foto, subir/confirmar foto, quitar foto)
      funcionan como se esperaba.

## 5. Testing automatizado (Playwright)

- [x] 5.1 Actualizado `playwright/specs/perfil_usuario_tickets.spec.js`: los asserts que apuntaban
      a `#PERFIL_FOTO_AVATAR`/`#PERFIL_FOTO_AVATAR_INICIALES` ahora apuntan al contenido que inyecta
      `construirAvatarUsuario` dentro de `#PERFIL_FOTO_AVATAR_WRAP` (helpers `avatarInterior`/
      `avatarImagen`). Corrido tras confirmación explícita del desarrollador, acotado a este spec
      (`npm test -- specs/perfil_usuario_tickets.spec.js`, instancia `CREAR`): 10/10 tests pasaron.

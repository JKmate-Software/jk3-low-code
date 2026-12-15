## 1. Namespace en FORM_SCRIPTS.js

- [ ] 1.1 En `170771190-FORM_SCRIPTS.js`, declarar `window.PerfilUsuarioTickets = { ... }` agrupando
      el estado actual (`fotoEstado`, `perfilUsuarioActual`) y las 17 funciones hoy colgadas de
      `window` (`perfilRepintarAvatar`, `cargarPerfilUsuarioActual`, `perfilFotoAbrirModal`,
      `perfilFotoElegirImagen`, `perfilFotoCargarImagen`, `perfilFotoDibujarEn`,
      `perfilFotoRepintar`, `perfilFotoClamparOffset`, `perfilFotoIniciarArrastre`,
      `perfilFotoMoverArrastre`, `perfilFotoTerminarArrastre`, `perfilFotoZoom`,
      `perfilFotoRuedaZoom`, `perfilFotoCancelar`, `perfilFotoConfirmarYGuardar`,
      `perfilFotoDejarSinFotoYGuardar`, `subirArchivoBase64AServidor`). Actualizar las llamadas
      internas entre esas funciones (ej. `perfilFotoRepintar` → `perfilFotoDibujarEn`) para que usen
      `PerfilUsuarioTickets.<funcion>`. Verificación: ninguna declaración `window.perfil*` ni
      `window.cargarPerfilUsuarioActual`/`window.subirArchivoBase64AServidor` queda en el archivo
      (grep sobre `170771190-FORM_SCRIPTS.js`).
- [ ] 1.2 En el mismo archivo, reemplazar las 6 ocurrencias de
      `document.getElementById('PERFIL_FOTO_CANVAS')` que solo ubican el elemento (para
      `.getContext('2d')`/`.width`) por `$('#PERFIL_FOTO_CANVAS')[0]`, según la convención JK3 de
      DOM exclusivamente con jQuery (design.md - Decisions). Dejar sin tocar
      `document.createElement('canvas')` (canvas off-screen que nunca se inserta en el DOM) y toda
      la API nativa de Canvas/`FileReader`/`Image`/`event.target.files`, que no tiene equivalente en
      jQuery. Verificación: `grep -n "document.getElementById"` sobre el archivo no devuelve
      coincidencias.

## 2. Actualizar los consumidores del namespace

- [ ] 2.1 En `170771190-FORM_ONLOAD.js`, cambiar las 7 llamadas directas
      (`cargarPerfilUsuarioActual()`, `perfilFotoIniciarArrastre`, `perfilFotoMoverArrastre`,
      `perfilFotoTerminarArrastre`, `perfilFotoZoom`, `perfilFotoRuedaZoom`,
      `perfilFotoElegirImagen`) por `PerfilUsuarioTickets.<funcion>` (directo o como handler de
      `$(...).on(...)`, ej. `$('#PERFIL_FOTO_ZOOM').on('input', PerfilUsuarioTickets.perfilFotoZoom)`).
      Verificación: `grep -n "perfilFoto\|cargarPerfilUsuarioActual"` sobre el archivo solo muestra
      ocurrencias prefijadas con `PerfilUsuarioTickets.`.
- [ ] 2.2 Actualizar `170771190-170772778-PERFIL_FOTO_CLICK.js` (`perfilFotoAbrirModal()` →
      `PerfilUsuarioTickets.perfilFotoAbrirModal();`). Verificación: el archivo solo invoca la
      función a través del namespace.
- [ ] 2.3 Actualizar `170771190-170772781-PERFIL_FOTO_INPUT_CHANGE.js`
      (`perfilFotoCargarImagen(event)` → `PerfilUsuarioTickets.perfilFotoCargarImagen(event);`).
      Verificación: ídem.
- [ ] 2.4 Actualizar `170771190-170772783-PERFIL_FOTO_CANCELAR_CLICK.js` (`perfilFotoCancelar()` →
      `PerfilUsuarioTickets.perfilFotoCancelar();`). Verificación: ídem.
- [ ] 2.5 Actualizar `170771190-170772784-PERFIL_FOTO_CONFIRMAR_CLICK.js`
      (`perfilFotoConfirmarYGuardar()` → `PerfilUsuarioTickets.perfilFotoConfirmarYGuardar();`).
      Verificación: ídem.
- [ ] 2.6 Actualizar `170771190-170772785-PERFIL_FOTO_SIN_FOTO_CLICK.js`
      (`perfilFotoDejarSinFotoYGuardar()` → `PerfilUsuarioTickets.perfilFotoDejarSinFotoYGuardar();`).
      Verificación: ídem.
- [ ] 2.7 Grep final de `window.perfil`, `window.cargarPerfilUsuarioActual` y
      `window.subirArchivoBase64AServidor` sobre los 7 archivos de `eventos/` del formulario:
      confirmar que no queda ninguna coincidencia (ni declaración ni llamada).

## 3. Revisión del resto del JS contra la convención JK3

- [ ] 3.1 Revisar los 7 archivos de evento del formulario contra
      `convenciones-jkmate:jk3-javascript-conventions` (uso de `eval`/`alert`/CDN —prohibidos—,
      `WebserviceJKMT.Ejecutar()`/`WebapiJKMT.llamada()` en vez de `fetch`/`XMLHttpRequest`/
      `$.ajax()` directos). No se esperan hallazgos nuevos (ya usan `BSAlert`/`WebserviceJKMT`/
      `WebapiJKMT` consistentemente), pero si aparece alguno fuera del alcance de esta tarea,
      documentarlo en un comentario de la tarea JKmate #7188 en vez de corregirlo acá. Verificación:
      comentario agregado a la tarea si hay hallazgos, o confirmación explícita en el cierre de que
      no se encontró ninguno.

## 4. Compilación y verificación

- [ ] 4.1 Ejecutar `compilar_y_previsualizar` sobre el formulario 170771190 y confirmar
      `exitoso: true`. Como esta tarea no toca `form.json`/estructura de controles, releer en frío
      `form.json` solo para confirmar que no cambió respecto de antes del change.
- [ ] 4.2 Verificación manual (no cubierta por Playwright: el formulario no está en
      `playwright/formularios.json`) del flujo completo de foto de perfil como usuario admin: abrir
      modal, elegir imagen, mover el zoom/arrastre, confirmar y guardar, y dejar sin foto. Requiere
      confirmación explícita del desarrollador (captura o descripción de lo visto) antes de dar la
      tarea por terminada.

## 5. Testing automatizado (Playwright)

El formulario `perfil_usuario_tickets` (170771190) no está en `playwright/formularios.json`, así
que el ritual smoke genérico (`playwright/specs/_smoke.spec.js`) no lo cubre todavía — agregarlo
está fuera del alcance de esta tarea de limpieza de JS. La verificación de este change queda a
cargo de 4.2 (verificación manual) y el `compilar_y_previsualizar` de 4.1.

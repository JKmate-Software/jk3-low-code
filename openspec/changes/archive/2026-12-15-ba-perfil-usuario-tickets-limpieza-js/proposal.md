**Tarea JKmate:** #7188 -- Revisar formulario perfil_usuario_tickets (170771190) y corregir malas prácticas de JS de eventos

## Why

El JS de eventos del formulario `perfil_usuario_tickets` (170771190) cuelga de `window` tanto el
estado (`window.perfilFotoEstado`) como todas las funciones del flujo de edición de foto de perfil
(`window.perfilRepintarAvatar`, `window.cargarPerfilUsuarioActual`, `window.perfilFotoAbrirModal`,
`window.perfilFotoElegirImagen`, `window.perfilFotoCargarImagen`, `window.perfilFotoDibujarEn`,
`window.perfilFotoRepintar`, `window.perfilFotoClamparOffset`, `window.perfilFotoIniciarArrastre`,
`window.perfilFotoMoverArrastre`, `window.perfilFotoTerminarArrastre`, `window.perfilFotoZoom`,
`window.perfilFotoRuedaZoom`, `window.perfilFotoCancelar`, `window.perfilFotoConfirmarYGuardar`,
`window.perfilFotoDejarSinFotoYGuardar`, `window.subirArchivoBase64AServidor`). Esto contamina el
scope global del navegador, con riesgo de colisión de nombres entre distintos
formularios/controles que puedan compartir la misma página. El motivo original era compartir estas
funciones entre archivos de evento distintos del mismo formulario (`FORM_onLoad.js` y los `*_CLICK`/
`*_CHANGE`), pero `window` no es la única forma de lograrlo.

## What Changes

- Reemplazar en `170771190-FORM_SCRIPTS.js` el uso de `window.*` por un único namespace propio del
  formulario (`PerfilUsuarioTickets = { ... }`), que agrupe el estado (`fotoEstado`) y las funciones
  actualmente colgadas de `window`.
- Actualizar las llamadas en `170771190-FORM_ONLOAD.js` y en los eventos `PERFIL_FOTO_CLICK`,
  `PERFIL_FOTO_INPUT_CHANGE`, `PERFIL_FOTO_CANCELAR_CLICK`, `PERFIL_FOTO_CONFIRMAR_CLICK`,
  `PERFIL_FOTO_SIN_FOTO_CLICK` para que invoquen las funciones a través del namespace nuevo
  (`PerfilUsuarioTickets.perfilFotoAbrirModal()`) en vez de la función global.
- Revisar el resto del JS de eventos del formulario contra la convención JK3
  (`convenciones-jkmate:jk3-javascript-conventions`): uso de jQuery vs `document.getElementById`/
  `querySelector`, ausencia de `eval`/`alert`/scripts de CDN, y uso de `WebserviceJKMT.Ejecutar()`/
  `WebapiJKMT.llamada()` en vez de `fetch`/`XMLHttpRequest`/`$.ajax` directos. Corregir lo que
  aparezca o, si el alcance es grande, documentarlo en un comentario de la tarea para evaluar por
  separado.
- Sin cambios de comportamiento visible: el flujo de edición/recorte de foto de perfil (abrir modal,
  elegir imagen, zoom/arrastre, confirmar/guardar, dejar sin foto) sigue funcionando igual.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

(ninguna — refactor interno de JS sin cambio de comportamiento observable; `skip_specs: true` en
`.openspec.yaml`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771190-perfil_usuario_tickets/eventos/`:
  - `170771190-FORM_SCRIPTS.js`
  - `170771190-FORM_ONLOAD.js`
  - `170771190-170772778-PERFIL_FOTO_CLICK.js`
  - `170771190-170772781-PERFIL_FOTO_INPUT_CHANGE.js`
  - `170771190-170772783-PERFIL_FOTO_CANCELAR_CLICK.js`
  - `170771190-170772784-PERFIL_FOTO_CONFIRMAR_CLICK.js`
  - `170771190-170772785-PERFIL_FOTO_SIN_FOTO_CLICK.js`
- **Tools MCP**: ninguna de estructura — son eventos ya existentes, se editan directamente los
  `.js` (regla de "Escritura sobre el VFS" de `CLAUDE.md`). Sí corresponde `compilar_y_previsualizar`
  al final.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna (no se agrega ningún webservice/browser/reporte; el acceso a red,
  si existe, debe seguir pasando por las dependencias ya linkeadas en
  `dependencias/dependencias.json`).

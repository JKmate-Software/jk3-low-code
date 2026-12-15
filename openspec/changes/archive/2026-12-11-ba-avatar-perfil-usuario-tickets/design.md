## Context

Ver `proposal.md` - Why/What Changes para la motivación y el alcance ampliado (migración completa
del formulario, no solo el `onLoad`). Estado actual relevante:

- `PERFIL_FOTO_AVATAR_WRAP` es hoy un control contenedor que además funciona como click-handler
  (`PERFIL_FOTO_CLICK`) para abrir la modal de recorte.
- `PERFIL_FOTO_AVATAR` (imagen) y `PERFIL_FOTO_AVATAR_INICIALES` (texto) son controles hermanos de
  `PERFIL_FOTO_AVATAR_WRAP`, togglados con `addClass('d-none')`/`removeClass('d-none')` según haya
  o no foto.
- Tres puntos del código tocan estos controles hoy: `cargarPerfilUsuarioActual()` (onLoad),
  `PERFIL_FOTO_CONFIRMAR_CLICK` (tras subir foto) y `PERFIL_FOTO_SIN_FOTO_CLICK` (tras quitar
  foto).
- `construirAvatarUsuario(tamano, fondo, nombreUsuario)` (ver
  `portal_de_tickets/componente-avatar-circular-compartido`) devuelve el HTML completo de un
  avatar (circulo+iniciales o circulo+foto) para un tamaño fijo; no expone controles separados.

## Goals / Non-Goals

**Goals:**
- Los tres flujos (carga inicial, confirmar recorte, quitar foto) pintan el avatar exclusivamente
  vía `construirAvatarUsuario`, sin lógica propia de cálculo de iniciales/color/visibilidad.
- El click para abrir la modal de recorte sigue funcionando exactamente igual que hoy (mismo
  elemento, mismo evento).
- Sin cambios de comportamiento visible para el usuario: mismo tamaño (64px/22px, `tamano=3`),
  mismos datos (`COLOR_PERFIL_JK`, `FOTO_USUARIO`, `NOMBRE_MOSTRAR`).

**Non-Goals:**
- No se modifica `construirAvatarUsuario` ni `plantilla.js` (fuera de alcance, ver proposal.md).
- No se tocan otros formularios que ya usan la función compartida.
- No se cambia el mecanismo de subida/recorte/zoom de la imagen (canvas, drag, slider) — solo cómo
  se pinta el resultado final en el avatar.

## Decisions

### Un solo contenedor en vez de 3 controles independientes
`PERFIL_FOTO_AVATAR_WRAP` se mantiene como el único contenedor del avatar (mismo ID, para no romper
el click-handler ya cableado al control padre). Su HTML equivalente (antes dos tags hijos,
`PERFIL_FOTO_AVATAR`/`PERFIL_FOTO_AVATAR_INICIALES`) ahora lo genera `construirAvatarUsuario`
dentro de `PERFIL_FOTO_AVATAR_WRAP` vía
`$('#PERFIL_FOTO_AVATAR_WRAP').html(construirAvatarUsuario(3, fondo, nombreMostrar))`.

**Corrección tras implementar (revisando `form.json` real)**: `PERFIL_FOTO_AVATAR` y
`PERFIL_FOTO_AVATAR_INICIALES` **no son controles JK3 independientes** — son tags `<img>`/`<span>`
embebidos como HTML crudo dentro del `TEXTO` de un único control HTMLBOX,
`PERFIL_FOTO_CONTENIDO` (`COD_PROCESO_SISTEMA_CONTROL: 170772779`), el mismo patrón que usan
`PERFIL_FOTO_CANVAS`/`PERFIL_FOTO_ZOOM` en otro HTMLBOX del formulario. No hay nada que eliminar
con `eliminar_control`: se usó `modificar_control` sobre `PERFIL_FOTO_CONTENIDO` para reescribir su
`TEXTO`, dejando `PERFIL_FOTO_AVATAR_WRAP` vacío (sin esos dos tags hijos).

Esto también obligó a mover el div `perfil-foto-avatar-overlay` (ícono lápiz al hacer hover) de
hijo de `PERFIL_FOTO_AVATAR_WRAP` a hermano suyo (dentro de un nuevo wrapper
`position-relative.perfil-foto-avatar-placeholder`) — si quedaba adentro, cada
`$('#PERFIL_FOTO_AVATAR_WRAP').html(...)` lo hubiera borrado junto con el resto del contenido
viejo, rompiendo el Goal de "sin cambios de comportamiento visible".

Alternativa descartada: mantener los 3 controles y solo usar `construirAvatarUsuario` para
calcular partes sueltas (ej. solo las iniciales). Se descarta porque reintroduce la misma
duplicación que esta propuesta busca eliminar — la función está pensada para devolver el
componente completo, no partes.

### Función auxiliar única para repintar el avatar
Se centraliza el repintado en una función nueva del propio formulario, `perfilRepintarAvatar(fila)`
(declarada en `SCRIPT`, llamada desde los 3 puntos), que arma `fondo` (foto si hay, si no color) y
llama a `construirAvatarUsuario(3, fondo, fila.NOMBRE_MOSTRAR)`, inyectando el resultado en
`PERFIL_FOTO_AVATAR_WRAP`. Evita triplicar la misma lógica de armado de `fondo` en los 3 call
sites (onLoad, confirmar recorte, quitar foto), cumpliendo la convención de JS de JK3 de no
repetir lógica inline en eventos.

### Nombre a mostrar en los flujos de confirmar/quitar foto
`PERFIL_FOTO_CONFIRMAR_CLICK` y `PERFIL_FOTO_SIN_FOTO_CLICK` no vuelven a invocar
`PROC_GET_PERFIL_USUARIO_ACTUAL` solo para repintar — ya tienen en memoria el `NOMBRE_MOSTRAR` y
`COLOR_PERFIL_JK` cargados por `cargarPerfilUsuarioActual()` al `onLoad` (se guardan en una
variable de estado del formulario, ej. `window.perfilUsuarioActual`), evitando una llamada a
webservice redundante solo para repintar el avatar.

## Risks / Trade-offs

- [Riesgo] Al eliminar `PERFIL_FOTO_AVATAR`/`PERFIL_FOTO_AVATAR_INICIALES`, cualquier otro evento
  o estilo CSS del formulario que los referencie por ID queda roto → Mitigación: revisar
  `form.html`/CSS del formulario (vía `obtener_estado_formulario` tras compilar) antes de dar la
  tarea por terminada, buscando esos IDs.
- [Riesgo] `construirAvatarUsuario` espera `nombreUsuario` como nombre completo (no iniciales) —
  si `NOMBRE_MOSTRAR` llegara vacío/null, el cálculo de iniciales interno (`toastNotifIniciales`)
  podría comportarse distinto al `perfilFotoIniciales` actual → Mitigación: mismo dato
  (`NOMBRE_MOSTRAR`) que ya se usa hoy, sin cambios en el SP; no se introduce un caso nuevo.

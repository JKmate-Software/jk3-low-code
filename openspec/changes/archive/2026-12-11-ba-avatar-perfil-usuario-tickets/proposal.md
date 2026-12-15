**Tarea JKmate:** #7185 -- Construir avatar de perfil en perfil_usuario_tickets reutilizando construirAvatarUsuario

## Why

El formulario `perfil_usuario_tickets` (170771190) pinta su avatar de perfil con lógica propia
(`cargarPerfilUsuarioActual()`, controles `PERFIL_FOTO_AVATAR`/`PERFIL_FOTO_AVATAR_WRAP`/
`PERFIL_FOTO_AVATAR_INICIALES`) duplicando una lógica de render (iniciales+color o foto) que ya se
centralizó en `construirAvatarUsuario` (`plantilla.js` de "Portal de Tickets"), justamente tomando
como una de sus referencias de tamaño (`tamano=3`, 64px) el propio avatar de este formulario. No
tiene sentido mantener dos implementaciones del mismo render cuando la plataforma ya resolvió una
compartida.

## What Changes

- El `onLoad` de `perfil_usuario_tickets` invoca `construirAvatarUsuario(3, fondo, nombreMostrar)`
  en vez de calcular iniciales a mano y togglear controles de foto/placeholder por separado.
- **Alcance ampliado tras resolver ambigüedad con el desarrollador**: dado que
  `PERFIL_FOTO_AVATAR_WRAP` es también el trigger de click que abre el modal de recorte
  (`carga-recorte-foto-perfil`) y que tanto esa carga como `quitar-foto-perfil` actualizan el
  avatar en pantalla tocando directamente `PERFIL_FOTO_AVATAR`/`PERFIL_FOTO_AVATAR_WRAP`/
  `PERFIL_FOTO_AVATAR_INICIALES` sin recargar la página, se migra el formulario completo: los tres
  flujos (carga inicial, confirmar recorte, quitar foto) pasan a re-renderizar el avatar invocando
  `construirAvatarUsuario` sobre un único contenedor, en vez de mantener esos tres controles como
  entidades toggleables independientes.
- El contenedor único resultante conserva el click-handler que hoy abre la modal de recorte
  (`PERFIL_FOTO_CLICK`), reasignado al nuevo contenedor.
- **BREAKING (interno al formulario)**: los controles `PERFIL_FOTO_AVATAR`,
  `PERFIL_FOTO_AVATAR_WRAP` y `PERFIL_FOTO_AVATAR_INICIALES` dejan de existir como controles
  independientes del formulario; se reemplazan por un único contenedor (`PERFIL_FOTO_AVATAR_WRAP`
  se conserva como ID del contenedor que recibe el HTML devuelto por `construirAvatarUsuario`, para
  no romper el click-handler ya cableado). Ningún otro formulario depende de estos controles (son
  privados de `perfil_usuario_tickets`), así que el impacto queda contenido a este formulario.

## Capabilities

### New Capabilities
(ninguna — se reutiliza la función compartida ya existente, no se crea una capability nueva)

### Modified Capabilities
- `perfil_usuario_tickets/avatar-foto-o-iniciales-perfil`: el pintado inicial del avatar pasa a
  resolverse invocando `construirAvatarUsuario` en vez de togglear controles de imagen/placeholder
  por separado.
- `perfil_usuario_tickets/carga-recorte-foto-perfil`: la actualización del avatar tras confirmar un
  recorte pasa a re-renderizar vía `construirAvatarUsuario` en vez de manipular
  `PERFIL_FOTO_AVATAR`/placeholder directamente.
- `perfil_usuario_tickets/quitar-foto-perfil`: la actualización del avatar tras quitar la foto pasa
  a re-renderizar vía `construirAvatarUsuario` en vez de manipular
  `PERFIL_FOTO_AVATAR`/`PERFIL_FOTO_AVATAR_WRAP`/`PERFIL_FOTO_AVATAR_INICIALES` directamente.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170771190-perfil_usuario_tickets/eventos/`
  — `170771190-FORM_onLoad.js` (llamada a `cargarPerfilUsuarioActual`, sin cambios de invocación),
  `170771190-FORM_SCRIPTS.js` (reescritura de `cargarPerfilUsuarioActual` y de las funciones que
  hoy togglean el avatar tras confirmar/quitar foto), `170771190-170772784-PERFIL_FOTO_CONFIRMAR_CLICK.js`,
  `170771190-170772785-PERFIL_FOTO_SIN_FOTO_CLICK.js`.
- **Tools MCP para el cambio estructural**: `eliminar_control` (para `PERFIL_FOTO_AVATAR` y
  `PERFIL_FOTO_AVATAR_INICIALES`, que dejan de existir como controles independientes) y
  `modificar_control`/`crear_control` según cómo quede modelado el contenedor único que recibe el
  HTML de `construirAvatarUsuario` (se decide en `design.md`). Protocolo de compilación
  obligatorio: `compilar_y_previsualizar` después de la tanda de cambios, antes de dar por cerrada
  la implementación.
- **Cambios de BD**: sin cambios de esquema — no hay DDL ni INSERT involucrado, es una migración
  puramente de JS/estructura de controles del lado del IDE JK3.
- **Dependencias nuevas**: ninguna — `plantilla.js` de "Portal de Tickets" (donde vive
  `construirAvatarUsuario`) ya está cargada en todos los formularios del portal, incluido este.

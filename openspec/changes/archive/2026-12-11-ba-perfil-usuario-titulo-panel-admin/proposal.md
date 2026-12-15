**Tarea JKmate:** #7178 -- Perfil de usuario: breadcrumb/titulo, panel de datos reales y restriccion a admin

## Why

`abm/perfil_usuario_tickets` quedó incompleto respecto al diseño ya validado en `abm/pruebaAdjuntos`:
no tiene título/breadcrumb, el panel de datos del usuario no existe (solo hay foto de perfil) y
cualquier usuario puede ver la opción "Perfil" en el menú, sin restricción por rol.

## What Changes

- Agregar un control de título "Perfil" en `abm/perfil_usuario_tickets`, replicando el control
  `TITULO_PERFIL` (COD_TIPO_CONTROL=39) de `abm/pruebaAdjuntos`, y el breadcrumb "Inicio > Perfil"
  vía `setBreadcrumb()` en `FORM_onLoad.js`, igual que ya hace `abm/pruebaAdjuntos`.
- Agregar un panel "Datos del usuario" debajo de `PERFIL_FOTO`, con campos Nombre, Alias, Email y
  Teléfono, alimentados con datos reales del usuario logueado (no hardcodeados).
- Crear un stored procedure Firebird nuevo (vía `db-scripts/perfil_usuario_tickets/pendientes/`) que
  devuelva esos datos reales del usuario actual.
- Crear un webservice nuevo a partir de ese procedure (`crear_webservice_desde_procedure`), linkearlo
  a `perfil_usuario_tickets`, y agregar un evento `onLoad` que lo invoque vía
  `WebserviceJKMT.Ejecutar()` para pintar el panel.
- Ocultar la sección "Foto de perfil" (control `PERFIL_FOTO` y su modal de carga/recorte) para
  usuarios que no sean `ES_ADMIN === 1` (mismo criterio que ya usa
  `misTareas/icono-perfil-condicional-admin`) — **corrección sobre el pedido original**: todo
  usuario puede entrar igual al formulario y ver/editar sus datos personales; lo único que se
  restringe por rol es la edición de la foto de perfil. La opción "Perfil" del menú NO se
  restringe, queda visible para todos.

## Capabilities

### New Capabilities
- `perfil_usuario_tickets/titulo-perfil`: título "Perfil" visible arriba del formulario, replicando
  el diseño de `prueba_adjuntos`.
- `perfil_usuario_tickets/panel-datos-usuario-real`: panel de datos del usuario logueado (nombre,
  alias, email, teléfono) debajo de la foto de perfil, alimentado por un webservice propio.
- `perfil_usuario_tickets/foto-perfil-solo-admin`: la sección "Foto de perfil" solo es visible para
  usuarios admin (`ES_ADMIN === 1`); la opción "Perfil" del menú y el resto del formulario quedan
  visibles para todos.

### Modified Capabilities
(ninguna — no se modifica ningún requirement ya existente de `perfil_usuario_tickets` como
`avatar-foto-o-iniciales-perfil`, `carga-recorte-foto-perfil` o `quitar-foto-perfil`; este change
solo agrega comportamiento nuevo al costado de ellos.)

## Impact

- **Formulario**: `JK3-ADA/Forms/170771190-perfil_usuario_tickets` (`abm/perfil_usuario_tickets`) —
  nuevo control de título, nuevo panel con sus campos, nuevo evento `onLoad` (o modificación del
  existente si ya hay uno).
- **Tools MCP de estructura**: `crear_control` (título, panel, campos), `crear_evento_formulario`
  (onLoad), `crear_webservice_desde_procedure`, `linkear_webservice_formulario`,
  `compilar_y_previsualizar` tras cada tanda de cambios.
- **Base de datos**: nuevo stored procedure Firebird para traer datos reales del usuario (nombre,
  alias, email, teléfono) — script en `db-scripts/perfil_usuario_tickets/pendientes/`, pendiente de
  confirmación del desarrollador antes de ejecutarse. Sin alteración de tablas existentes.
  `PROC_GET_PERFIL_USUARIO_ACTUAL` no se modifica.
- **Menú / layout**: sin cambios — se investigó la ubicación de la entrada "Perfil" (ver
  `design.md`), pero finalmente no se restringe; queda visible para todos los usuarios.
- **Dependencias nuevas**: el webservice nuevo deberá declararse en
  `JK3-ADA/Forms/170771190-perfil_usuario_tickets/dependencias/dependencias.json` una vez creado y
  linkeado.

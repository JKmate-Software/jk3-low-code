**Tarea JKmate:** #7177 -- Avatar de usuario unificado (color/foto) en plantilla Portal de Tickets

## Why

Varios formularios del Portal de Tickets (`dashboardTicketsInterno`, `misTareas`, `detalleTicket`,
`pruebaAdjuntos`) arman por separado su propio `div` de avatar circular con iniciales + color de
fondo, cada uno con su propia copia de la lógica -- no hay mecanismo de import entre archivos de
eventos de JK3, así que cada formulario duplica el cálculo. Además, ninguno soporta mostrar una foto
de perfil real cuando el usuario tiene una cargada: siempre muestran iniciales sobre un color.
`plantilla.js` (Plantilla "Portal de Tickets") ya se carga en todos los formularios del portal y ya
centraliza otra lógica compartida (la paleta de prioridades), por lo que es el lugar natural para un
componente de avatar realmente compartido.

## What Changes

- Agregar a `plantilla.js` una función compartida con firma
  `construirAvatarUsuario(tamano, fondo, nombreUsuario)` que arma el HTML de un avatar circular,
  detectando sola si `fondo` es un color (arranca con `#`) o una URL/ruta de imagen. El tercer
  parámetro recibe el **nombre completo** del usuario (ej. "Bautista Rodriguez"), no las iniciales ya
  calculadas -- la función reutiliza internamente `toastNotifIniciales(nombre)` (ya existente en el
  mismo `plantilla.js`, agregada para `ba-bsnotify-toast-notificaciones`) para derivar las iniciales a
  mostrar, evitando una segunda copia de esa lógica.
- Soportar 3 tamaños predefinidos (30px/12px, 38px/12px, 64px/22px), calcados pixel a pixel de los 3
  usos de referencia ya existentes en el sistema.
- Si `fondo` viene vacío, usar el color default ya establecido en el sistema (`#3B82F6`).
- No se migra ningún formulario existente a este componente en este change (ver Fuera de alcance).

## Capabilities

### New Capabilities
- `portal_de_tickets/componente-avatar-circular-compartido`: función compartida en `plantilla.js`
  que arma el HTML de un avatar circular (iniciales+color o foto) en 3 tamaños predefinidos,
  reutilizable desde cualquier formulario del Portal de Tickets.

### Modified Capabilities
(ninguna -- este change no altera el comportamiento observable de `portal_de_tickets/avatar-iniciales-header`,
`portal_de_tickets/cache-color-perfil-avatar-header`, `dashboardTicketsInterno/avatar-iniciales-pendientes-responsable`,
`detalle_ticket_interno/avatar-iniciales-panel-agenda` ni `perfil_usuario_tickets/avatar-foto-o-iniciales-perfil`:
ninguno de esos formularios se migra a la nueva función compartida en este change, esa migración queda
fuera de alcance y se evalúa formulario por formulario en tareas aparte)

## Impact

- Código/formulario afectado: `Plantillas/Portal de Tickets/plantilla.js` (ruta completa dentro del
  checkout de la instancia: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js`) -- se agrega una
  función nueva, sin tocar las existentes (campanita de notificaciones, sidebar, paleta de
  prioridades, etc.).
- Tools MCP para el cambio estructural: ninguna -- `plantilla.js` es un archivo de evento/script ya
  existente, la función nueva se agrega editando directamente el `.js` (no es un control/columna de
  grilla que requiera `crear_control`/`modificar_control`). Tras el cambio corresponde igual
  `compilar_y_previsualizar` sobre algún formulario que cargue la plantilla, para regenerar y
  verificar que no rompe nada ya cargado.
- Cambios de BD: sin cambios de esquema en este change. La "Segunda parte" descripta en la tarea
  original (modificar `COLOR_PERFIL_JK`/stored procedures para que devuelvan también la foto de
  perfil) queda explícitamente fuera de alcance de este change -- no se declara ninguna tarea de BD
  aquí.
- Dependencias nuevas a declarar en `dependencias.json`: ninguna -- no se linkea ningún
  webservice/browser/reporte nuevo, es una función JS pura sin llamadas a red.

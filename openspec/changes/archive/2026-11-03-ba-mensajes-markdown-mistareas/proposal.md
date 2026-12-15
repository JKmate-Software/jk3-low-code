**Tarea JKmate:** #6607 -- Soporte de Markdown en los mensajes del chat de "Control de horarios"
(abm/misTareas)

## Why

El chat de "Control de horarios" (`#contenedor-mensajes`) del modal de detalle de tarea de
`abm/misTareas` muestra `item.MENSAJE` como texto plano (con `white-space: pre-wrap` para respetar
saltos de línea simples), mientras que la descripción de la tarea (`tarea.DESCRIPCION`), en el mismo
formulario, ya se renderiza con `marked.parse(texto, { breaks: true })`. Esto deja al chat sin
soporte de negrita, listas, encabezados ni otros elementos de Markdown que sí tiene el resto del
formulario, una inconsistencia ya señalada como pendiente en el change archivado
`ba-saltos-linea-mensajes-markdown` (tarea JKmate #6551).

## Objetivos

- Que `item.MENSAJE` en `recargarMensajes()` (`170421183-FORM_SCRIPTS.js`, línea ~2151) se renderice
  con `marked.parse(item.MENSAJE || '', { breaks: true })` en vez de insertarse como texto plano,
  siguiendo el mismo patrón ya usado para `tarea.DESCRIPCION` en este mismo archivo.
- Mantener el contenedor con el mismo estilo visual general (tipografía, tamaño, colores de fondo
  por mensaje propio/ajeno) que tiene hoy.
- Verificar que un mensaje existente con saltos de línea simples se siga viendo bien una vez que el
  texto pase por `marked` (`breaks: true` debería cubrir el mismo caso que hoy cubre
  `white-space: pre-wrap`, pero conviene confirmarlo).

## Fuera de alcance

- No se decide ni se implementa sanitización/escape de HTML (XSS) de `item.MENSAJE` en este cambio.
  Es un hallazgo ya documentado en el change archivado `ba-saltos-linea-mensajes-markdown`
  (`tasks.md`, punto 3.4): hoy el mensaje se inserta sin escapar HTML, y `tarea.DESCRIPCION` tampoco
  se sanitiza en este formulario. Si se decide resolverlo, es una tarea aparte.
- No se toca el renderizado de `NOTA`/`NOTA_FIN` en `#contenedor-historial` (historial de horarios,
  función `visorHistorial`) ni ningún otro punto de renderizado de este formulario -- el pedido es
  puntual al chat de mensajes.
- No se centraliza la configuración de `marked` para otros formularios (`detalleTicket`,
  `detalleTicketInterno`, `pruebaAdjuntos`) -- cada uno ya tiene su propio `FORM_SCRIPTS.js`.

## Criterios de aceptación

- Un mensaje nuevo escrito con sintaxis Markdown (negrita, lista, encabezado) en el chat de
  "Control de horarios" de `abm/misTareas` se renderiza como HTML correspondiente, no como texto
  plano con los símbolos literales.
- Un mensaje existente con un salto de línea simple se sigue viendo en líneas separadas.
- Un mensaje sin ningún markup especial se sigue viendo igual que antes (sin romper mensajes ya
  cargados).
- `compilar_y_previsualizar` de `abm/misTareas` termina con `exitoso: true` tras el cambio.

## What Changes

- `recargarMensajes()` (`170421183-FORM_SCRIPTS.js`, función del evento SCRIPT, línea ~2151) renderiza
  `item.MENSAJE` con `marked.parse(item.MENSAJE || '', { breaks: true })` en vez de insertarlo como
  texto plano con `white-space: pre-wrap`, siguiendo el mismo patrón ya usado para
  `tarea.DESCRIPCION` en este archivo.
- Se mantiene el estilo visual general del contenedor (tipografía, tamaño, colores de fondo por
  mensaje propio/ajeno).

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `misTareas/salto-linea-mensaje-chat`: el requirement pasa de "mostrar los saltos de línea tal como
  fueron escritos" a "renderizar el mensaje como Markdown (incluyendo saltos de línea simples vía
  `breaks: true`)", ampliando el soporte a negrita, listas, encabezados, etc.

## Impact

- **Código/formulario afectado**: `abm/misTareas` (`170421183-misTareas`), evento
  `170421183-FORM_SCRIPTS.js`, función `recargarMensajes()` (línea ~2151). Es edición directa de un
  evento ya existente — no requiere `crear_evento_formulario`.
- **Tools MCP**: ninguna de estructura (no hay controles/columnas nuevos); solo
  `compilar_y_previsualizar(170421183)` al final, para regenerar `form.html`/`form.json`.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna — `marked` ya está cargado en el formulario y ya se usa en el
  mismo archivo para `tarea.DESCRIPCION`; no hay nada nuevo que declarar en `dependencias.json`.
- **Testing**: `playwright/specs/mistareas.spec.js` suma caso(s) que verifiquen el render de Markdown
  en el chat (negrita/lista/encabezado), que un salto de línea simple existente se siga viendo en
  líneas separadas, y que un mensaje sin markup no se rompa -- reutilizando el patrón de mock de
  `PROC_GET_MENSAJES_ASIGNACION` ya usado por los casos de `ba-saltos-linea-mensajes-markdown`.

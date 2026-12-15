**Tarea JKmate:** #7179 -- Agregar opción "Perfil" en sidebar y topbar del portal de tickets

## Why

El formulario `perfil_usuario_tickets` (`/abm/perfil_usuario_tickets`) ya existe pero no tiene ningún
punto de entrada visible en la Plantilla "Portal de Tickets": ni el sidebar (completo o reducido) ni
el ícono de avatar del topbar navegan hacia él hoy. Los usuarios no tienen forma de llegar a su propia
sección de Perfil salvo escribiendo la URL de memoria, y eso incluye también a los usuarios internos
tercerizados/externos (`PROPIO=0`) que hoy ven un sidebar reducido a 4 ítems.

## What Changes

- Agregar un ítem "Perfil" al sidebar **completo** del Portal de Tickets
  (`crearListadoTiposReclamosMenu()` en `plantilla.js`), que navegue a `/abm/perfil_usuario_tickets`,
  reordenando el bloque final de ítems para que quede **"Perfil" penúltimo y "Notificaciones"
  último** (hoy, para el caso admin, "Factura proveedor" aparece después de "Notificaciones" -- pasa a
  ubicarse antes de "Perfil").
- Agregar el mismo ítem "Perfil" al sidebar **reducido** de usuarios `PROPIO=0`, con el mismo criterio
  de orden: "Perfil" penúltimo, "Notificaciones" último (hoy ese sidebar tiene 4 ítems fijos con
  "Notificaciones" en 3er lugar, antes de "Guías y ayuda"; pasa a 5 ítems).
- Actualizar el guard de navegación por URL directa de usuarios `PROPIO=0` (mismo bloque de
  `crearListadoTiposReclamosMenu()`) para sumar `/abm/perfil_usuario_tickets` a `rutasPermitidas` --
  sin este cambio, el nuevo ítem/link sería visible pero el guard redirigiría a "Mi agenda" antes de
  mostrar la página.
- Convertir el bloque `.contenedor-perfil` del topbar (`plantilla.html`, hoy un `<div>` sin
  interacción) en un link (`<a href="/abm/perfil_usuario_tickets">`) hacia el mismo destino -- ruta
  fija, sin parámetros ni lógica condicional, por lo que no requiere handler JS. Visible y funcional
  para **todos** los perfiles de usuario, incluido `PROPIO=0`.

## Capabilities

### New Capabilities
- `portal_de_tickets/acceso-perfil-sidebar-topbar`: ítem "Perfil" (penúltimo, antes de
  "Notificaciones") en el sidebar completo y en el reducido, más el link de navegación en el avatar
  del topbar del Portal de Tickets, los tres hacia `/abm/perfil_usuario_tickets` y visibles para todos
  los perfiles de usuario.

### Modified Capabilities
- `portal_de_tickets/restriccion-navegacion-propio`: el sidebar reducido de usuarios `PROPIO=0` pasa
  de 4 a 5 ítems fijos (se suma "Perfil") y el guard de navegación por URL directa suma
  `/abm/perfil_usuario_tickets` a las rutas permitidas para ese perfil.

(`avatar-iniciales-header` y `componente-avatar-circular-compartido` no se modifican -- solo definen
el render visual del avatar, no su navegación.)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.html` (línea ~106, bloque `.contenedor-perfil`
    del topbar: pasa de `<div>` a `<a href="/abm/perfil_usuario_tickets">`).
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (función `crearListadoTiposReclamosMenu()`:
    agregar el `<a class="nav-link">` del ítem "Perfil" al template del sidebar completo -- ~línea
    628 -- y al del sidebar reducido -- ~línea 608 --, reordenando ambos; sumar
    `/abm/perfil_usuario_tickets` a `rutasPermitidas` -- ~línea 600).
- **Tools MCP**: ninguna -- `plantilla.html`/`plantilla.js` de una Plantilla se editan directo (no son
  un formulario Low-Code con `form.json`/`form.json` regenerado por compilación); no aplica el
  protocolo de `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna -- el destino es un formulario ya existente del mismo sistema
  (`/abm/perfil_usuario_tickets`), no un webservice/browser/reporte a linkear.

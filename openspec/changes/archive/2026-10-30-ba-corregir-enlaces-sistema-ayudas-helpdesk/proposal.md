**Tarea JKmate:** #6507 -- Corregir enlaces al sistema de ayudas (ABM / HelpDesk)

## Why

Los enlaces "Guias y ayuda" / "Novedades" del sidebar del Portal de Tickets quedaron apuntando a
URLs viejas que ya no resuelven (dan error al abrir), tanto para el usuario admin/dev como para el
cliente. Es urgente corregirlos para que el acceso a la ayuda vuelva a funcionar.

## What Changes

- Corregir los 3 enlaces hardcodeados al HelpDesk en `plantilla.js` del Portal de Tickets,
  reemplazando la URL absoluta hardcodeada (que apuntaba a un host/puerto viejo y distinto según
  rol admin/dev o cliente) por la ruta relativa `/abm/helpDesk`, que resuelve siempre contra el
  dominio donde esté corriendo el portal:
  - Rama admin/dev (`esAdmin = _usuario.DE_CREAR === 1`, incluida la rama `propioLimitado`):
    `http://telemedicina.jakemate.net:19080/abm/helpDesk` -> `/abm/helpDesk`.
  - Rama cliente (no admin): `http://telemedicina.jakemate.net:1908${esAdmin ? "0" : "2"}/abm/helpDesk`
    (ambas ramas del ternario) -> `/abm/helpDesk`, eliminando el ternario de host/puerto por
    completo ya que deja de ser necesario.

## Capabilities

### New Capabilities
- `portal_de_tickets/correccion-url-enlace-ayuda`: define que los enlaces de ayuda (HelpDesk) del
  sidebar usan una ruta relativa, no una URL absoluta con host/puerto hardcodeado.

### Modified Capabilities
(ninguna -- no hay spec previa sobre la URL de destino de estos enlaces)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Plantillas/Portal de Tickets/plantilla.js` (3
  ocurrencias hardcodeadas del enlace al HelpDesk, dentro de `crearListadoTiposReclamosMenu`).
- **Tools MCP**: ninguna -- es edición directa de un archivo de plantilla (no es un control/evento
  de un formulario JK3 regenerado por `compilar_y_previsualizar`).
- **Cambios de BD**: sin cambios de esquema.
- **Dependencias nuevas**: ninguna a declarar en `dependencias/dependencias.json` (no se agrega
  webservice/browser/reporte nuevo).

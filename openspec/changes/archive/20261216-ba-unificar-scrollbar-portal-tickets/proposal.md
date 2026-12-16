**Tarea JKmate:** #7265 -- Unificar scrollbar custom del Portal de Tickets vía plantilla

## Why

El estilo de scrollbar personalizada (barra delgada, pista y thumb grises) hoy solo existe embebido
como `<style>` inline en el control HTMLBOX de `detalleTicketInterno` (`CONTROL_FORM_1704234`), pese a
que el HTML de ese control ya marca el contenedor con la clase `.scroll-personalizado` pensando en
reutilizarla. Cualquier otro formulario montado sobre la plantilla "Portal de Tickets" que quiera el
mismo estilo de scroll tendría que repetir ese bloque `<style>` control por control. Llevarlo a
`plantilla.css` lo deja disponible una sola vez para toda la plantilla.

## What Changes

- Se agrega a `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` la regla de scrollbar personalizada
  (ancho, pista, thumb y su estado `:hover`), bajo el selector `*::-webkit-scrollbar` (global, con
  `!important` en cada propiedad), para que aplique a cualquier scrollbar de la plantilla sin
  depender de que un elemento puntual lleve una clase. Ver `design.md` ("Decisions" y "Risks") por
  qué se descartó la versión scopeada a `.scroll-personalizado`.
- Se elimina del `TEXTO` del control HTMLBOX `CONTROL_FORM_1704234` (`detalleTicketInterno`) el bloque
  `<style>` de scrollbar que queda duplicado; las reglas de `.contenedor-texto-mensaje` (no son
  scrollbar) permanecen igual, en el mismo control.

## Capabilities

### New Capabilities
- `portal_de_tickets/scrollbar-personalizada-unificada`: estilo de scrollbar personalizada (ancho,
  colores de pista/thumb, estado hover) para `.scroll-personalizado` a nivel plantilla "Portal de
  Tickets", en vez de repetido por formulario.

### Modified Capabilities
(ninguna — no se encontró spec existente sobre el scrollbar embebido de detalleTicketInterno; es
comportamiento visual nuevo a nivel plantilla, no una regla de negocio documentada previamente)

## Impact

- **Código/formulario afectado**:
  - `JK3-ADA/Plantillas/Portal de Tickets/plantilla.css` (edición directa de archivo — es un recurso de
    plantilla, no un formulario con form.json/form.html de solo lectura).
  - `JK3-ADA/Forms/170421176-detalleTicketInterno/` — control HTMLBOX `CONTROL_FORM_1704234`
    (`COD_PROCESO_SISTEMA_CONTROL` 17042152). El formulario no está tomado en esta instancia; requiere
    checkout previo (`jkmate-form-checkout`) antes de modificarlo.
- **Tools MCP para el cambio estructural**: `modificar_control` sobre `CONTROL_FORM_1704234` para
  actualizar su `TEXTO` (quitar el `<style>` de scrollbar), seguido de `compilar_y_previsualizar`.
- **Cambios de BD**: sin cambios de esquema (no hay tablas, SPs, generadores ni triggers involucrados).
- **Dependencias nuevas**: ninguna (no se linkea ningún webservice/browser/reporte nuevo).

## Purpose

Define cómo la cotización del CRM elige la plantilla de cuota periódica a partir de la sucursal
seleccionada, usando la plantilla configurada por plan y sucursal, y cómo la envía al listado de
productos.

## ADDED Requirements

### Requirement: Plantilla según la sucursal elegida
Cuando el precompilador activo es `PRJ_ROVIEDO`, al elegir una sucursal en `selSucursal` del formulario
`abm/crm_cotizacion_productos` el sistema SHALL buscar las plantillas configuradas para esa sucursal en
los planes de servicios sociales vigentes y no institucionales, y SHALL:
- con exactamente una plantilla, seleccionarla en `selPlantillaCuotaPer`;
- sin plantilla configurada, dejar seleccionada la plantilla por defecto de la macro `CRMPLNTDEF` (o
  ninguna, si la macro no tiene valor);
- con más de una plantilla distinta, mostrar un aviso de mala configuración y dejar
  `selPlantillaCuotaPer` sin plantilla seleccionada.

#### Scenario: Sucursal con plantilla configurada
- **WHEN** con `PRJ_ROVIEDO` activo el usuario elige una sucursal cuyos planes vigentes tienen
  configurada una única plantilla (por ejemplo, ACOMPAÑAR)
- **THEN** `selPlantillaCuotaPer` queda con esa plantilla seleccionada

#### Scenario: Sucursal sin plantilla configurada (Tierra del Fuego)
- **WHEN** con `PRJ_ROVIEDO` activo el usuario elige una sucursal cuyos planes no tienen plantilla
  configurada
- **THEN** `selPlantillaCuotaPer` queda con la plantilla de `CRMPLNTDEF`, como antes de este cambio

#### Scenario: Cambio de sucursal
- **WHEN** el usuario elige una sucursal con plantilla configurada y después cambia a una sin plantilla
- **THEN** `selPlantillaCuotaPer` vuelve a la plantilla de `CRMPLNTDEF`

#### Scenario: Más de una plantilla para la sucursal
- **WHEN** con `PRJ_ROVIEDO` activo el usuario elige una sucursal cuyos planes vigentes tienen
  configuradas dos o más plantillas distintas
- **THEN** el sistema muestra un aviso indicando que la sucursal tiene más de una plantilla configurada
  y `selPlantillaCuotaPer` queda sin plantilla seleccionada

#### Scenario: Otro precompilador
- **WHEN** el precompilador activo no es `PRJ_ROVIEDO`
- **THEN** la selección de plantilla se comporta como antes de este cambio (no depende de la sucursal)

### Requirement: Plantilla enviada al listado de productos
Al cotizar, el formulario `abm/crm_cotizacion_productos` SHALL enviar al listado de productos la
plantilla seleccionada en `selPlantillaCuotaPer` (vacía solo si no hay ninguna seleccionada).

#### Scenario: Cotizar con plantilla seleccionada
- **WHEN** el usuario cotiza con una plantilla seleccionada en `selPlantillaCuotaPer`
- **THEN** el listado de productos se pide con el código de esa plantilla

#### Scenario: Productos filtrados por sucursal
- **WHEN** con `PRJ_ROVIEDO` activo el usuario cotiza en una sucursal que no es de Tierra del Fuego, con
  la plantilla ACOMPAÑAR seleccionada, y la categoría de esa plantilla no tiene entidad por defecto
- **THEN** el listado muestra solo los productos cuyo plan maestro está habilitado en esa sucursal

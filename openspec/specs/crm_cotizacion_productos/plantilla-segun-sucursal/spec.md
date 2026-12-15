# plantilla-segun-sucursal Specification

## Purpose

Define cómo la cotización del CRM elige la plantilla de cuota periódica a partir de la sucursal
seleccionada, usando la plantilla configurada por plan y sucursal, y cómo la envía al listado de
productos.

## Requirements

### Requirement: Plantilla según la sucursal elegida
Cuando el precompilador activo es `PRJ_ROVIEDO`, al elegir una sucursal en `selSucursal` del formulario
`abm/crm_cotizacion_productos` (evento `onSelectItem`) el sistema SHALL buscar con
`PROC_GET_PLANT_X_SUC_PLAN_SS` las plantillas configuradas para esa sucursal en
`PLAN_SERV_SOC_SUCURSALES`, en los planes de servicios sociales vigentes y no institucionales, y SHALL:
- con exactamente una plantilla, seleccionarla en `selPlantillaCuotaPer`;
- sin plantilla configurada, dejar seleccionada la plantilla por defecto de la macro `CRMPLNTDEF` (o
  ninguna, si la macro no tiene valor);
- con más de una plantilla distinta, mostrar un aviso de mala configuración y dejar
  `selPlantillaCuotaPer` sin plantilla seleccionada.

#### Scenario: Sucursal con plantilla configurada
- **WHEN** con `PRJ_ROVIEDO` activo el usuario elige en `selSucursal` una sucursal cuyos planes vigentes
  tienen configurada en `PLAN_SERV_SOC_SUCURSALES` una única plantilla (por ejemplo, ACOMPAÑAR)
- **THEN** `selPlantillaCuotaPer` queda con esa plantilla seleccionada

#### Scenario: Sucursal sin plantilla configurada (Tierra del Fuego)
- **WHEN** con `PRJ_ROVIEDO` activo el usuario elige en `selSucursal` una sucursal para la que
  `PROC_GET_PLANT_X_SUC_PLAN_SS` no devuelve plantillas
- **THEN** `selPlantillaCuotaPer` queda con la plantilla de `CRMPLNTDEF`, como antes de este cambio

#### Scenario: Cambio de sucursal
- **WHEN** el usuario elige en `selSucursal` una sucursal con plantilla configurada y después cambia a
  una sin plantilla
- **THEN** `selPlantillaCuotaPer` vuelve a la plantilla de `CRMPLNTDEF`

#### Scenario: Más de una plantilla para la sucursal
- **WHEN** con `PRJ_ROVIEDO` activo el usuario elige en `selSucursal` una sucursal para la que
  `PROC_GET_PLANT_X_SUC_PLAN_SS` devuelve dos o más plantillas distintas
- **THEN** el sistema muestra un aviso (`BSAlert`) indicando que la sucursal tiene más de una plantilla
  configurada y `selPlantillaCuotaPer` queda sin plantilla seleccionada

#### Scenario: Otro precompilador
- **WHEN** el precompilador activo no es `PRJ_ROVIEDO`
- **THEN** la selección de plantilla en `selPlantillaCuotaPer` se comporta como antes de este cambio (no
  depende de la sucursal)

### Requirement: Plantilla enviada al listado de productos
Al cotizar, el formulario `abm/crm_cotizacion_productos` SHALL enviar al listado de productos
(`ws_crm_listar_planes`, parámetro `COD_PLANTILLA`) la plantilla seleccionada en
`selPlantillaCuotaPer` (vacía solo si no hay ninguna seleccionada).

#### Scenario: Cotizar con plantilla seleccionada
- **WHEN** el usuario cotiza con una plantilla seleccionada en `selPlantillaCuotaPer`
- **THEN** `ws_crm_listar_planes` se invoca con `COD_PLANTILLA` igual al código de esa plantilla

#### Scenario: Productos filtrados por sucursal
- **WHEN** con `PRJ_ROVIEDO` activo el usuario cotiza en una sucursal que no es de Tierra del Fuego, con
  la plantilla ACOMPAÑAR seleccionada, y la categoría de esa plantilla (`CAT_CUOTAS_PERIODICAS`) tiene
  `COD_ENTIDAD_XDEF` nulo
- **THEN** `PROC_GET_PRODUCTOS_SERV2` devuelve solo los productos cuyo plan maestro está habilitado en
  esa sucursal en `PLAN_SERV_SOC_SUCURSALES`

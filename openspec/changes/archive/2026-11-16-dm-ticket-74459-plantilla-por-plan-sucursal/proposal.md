**Ticket JKmate:** #74459 -- CRM - Con unico Plan

## Why

En el CRM de Ramón Oviedo (`PRJ_ROVIEDO`), las sucursales que no son de Tierra del Fuego tienen que
cotizar el plan ACOMPAÑAR nacional con su propia plantilla de cuota periódica (y, por esa plantilla, su
propio talonario de facturación). Hoy la cotización siempre usa la plantilla por defecto de la macro
`CRMPLNTDEF`, sin importar la sucursal elegida, y no hay dónde configurar qué plantilla corresponde a un
plan en una sucursal.

## What Changes

- Nueva columna `COD_PLANTILLA_CUOTA_PERIODICA` (admite NULL, FK a `PLANTILLAS_CUOTAS_PERIODICAS`) en
  `PLAN_SERV_SOC_SUCURSALES`. NULL conserva el comportamiento actual (plantilla de `CRMPLNTDEF`, caso
  Tierra del Fuego).
- ABM de planes de servicios sociales: la grilla "Sucursales" suma una columna "Plantilla" para cargar
  la plantilla de cada par plan + sucursal.
- SP y webservice nuevos `PROC_GET_PLANT_X_SUC_PLAN_SS`: dada una sucursal, devuelven las plantillas
  configuradas en los planes vigentes y no institucionales de esa sucursal.
- Cotización del CRM: al elegir la sucursal, si hay una plantilla configurada se selecciona; si no hay,
  queda la de `CRMPLNTDEF`; si hay más de una (mala configuración) se avisa y no se elige ninguna.
- Corrección de bug en la cotización: el listado de productos (`ws_crm_listar_planes`) recibía
  `COD_PLANTILLA` siempre vacío (`$("selPlantillaCuotaPer")` sin `#`). Ahora recibe la plantilla
  elegida.

Ya funciona y no se toca: el filtro de productos por sucursal según el plan maestro
(`PROC_GET_PRODUCTOS_SERV2`) y el talonario por plantilla + sucursal al crear el precontrato
(`PROC_INSERT_PRE_CONFIG`, desde `PLANTILLAS_CUOTAS_PE_SUCURSALES`).

### Fuera de alcance

- Comisiones por rango etario por vendedor (pedido original del ticket y texto de aceptación del
  presupuesto): se trata en otro change.
- `UNIR_PLAN_SS`: al unificar planes, mueve las sucursales del plan eliminado al plan que queda pero no
  copia `COD_PLANTILLA_CUOTA_PERIODICA`. Si se unifican planes con plantilla configurada, hay que cargar
  la plantilla a mano en el plan que queda desde el ABM, o ampliar el SP en otro change.
- Configuración de datos (manual, no la hace el change): asignar la plantilla ACOMPAÑAR a los
  vendedores (desarrollador); cargar las filas ACOMPAÑAR x sucursal en
  `PLANTILLAS_CUOTAS_PE_SUCURSALES` y asociar los planes ACOMPAÑAR solo a las sucursales que no son de
  Tierra del Fuego (Angélica).

## Capabilities

### New Capabilities
- `plan_servicios_sociales/plantilla-por-sucursal-plan`: configurar en el ABM de planes la plantilla de
  cuota periódica de cada par plan + sucursal.
- `crm_cotizacion_productos/plantilla-segun-sucursal`: en la cotización del CRM, elegir la plantilla
  según la sucursal seleccionada y enviarla al listado de productos.

### Modified Capabilities
- Ninguna (la spec existente `crm_cotizacion_productos/visibilidad-select-sucursal-por-prj` no cambia).

## Impact

**Formularios afectados**
- `JK3-ADA/Forms/100841039-plan_servicios_sociales/` (`abm/plan_servicios_sociales`): grilla
  DATAGRID `CONTROL_FORM_1111698` (`TABLA_ASOCIADA` `PLAN_SERV_SOC_SUCURSALES`), columna nueva.
- `JK3-ADA/Forms/111741626-crm_cotizacion_productos/` (`abm/crm_cotizacion_productos`): evento nuevo
  `onSelectItem` de `selSucursal` (1117411069); `eventos/111741626-FORM_SCRIPTS.js` (función nueva y
  corrección de la línea 248).

**Tools MCP**
- `agregar_columna_grilla` (columna "Plantilla" en `CONTROL_FORM_1111698`).
- `crear_webservice_desde_procedure` (`PROC_GET_PLANT_X_SUC_PLAN_SS`, linkeado a
  `crm_cotizacion_productos`).
- `crear_evento_control` (`onSelectItem` de `selSucursal`).
- `compilar_y_previsualizar` en ambos formularios.

**Base de datos**
- `ALTER TABLE PLAN_SERV_SOC_SUCURSALES` + FK nueva:
  `db-scripts/plan_servicios_sociales/pendientes/plan-serv-soc-sucursales-plantilla.sql`.
- SP nuevo `PROC_GET_PLANT_X_SUC_PLAN_SS`:
  `db-scripts/crm_cotizacion_productos/pendientes/proc-get-plant-x-suc-plan-ss.sql`.

**Dependencias nuevas a declarar** (`dependencias/dependencias.json` de `crm_cotizacion_productos`)
- Webservice `PROC_GET_PLANT_X_SUC_PLAN_SS`.

**Consumidores de objetos existentes**
- `PLAN_SERV_SOC_SUCURSALES` (columna nueva NULL, riesgo BAJO): la usan `PROC_GET_PLANES_SERV_SOC`,
  `PROC_GET_PRODUCTOS_SERV2`, `PROC_GET_SUC_X_PLAN_SER_SOC` y `UNIR_PLAN_SS`. Todos nombran columnas
  explícitas (sin `SELECT *` ni `INSERT` sin lista), así que no los afecta. `UNIR_PLAN_SS` no arrastra
  la columna nueva (ver Fuera de alcance).
- `ws_crm_listar_planes` → `PROC_GET_PRODUCTOS_SERV2` (riesgo MEDIO, por la corrección del bug): al
  pasar a recibir la plantilla real, si la categoría de la plantilla (`CAT_CUOTAS_PERIODICAS`) tiene
  `COD_ENTIDAD_XDEF`, el SP filtra por entidad de convenio y **deja de filtrar por sucursal**. En
  DESARROLLO lo tienen 254 de 261 plantillas. Requisito de configuración: las categorías de las
  plantillas que use el CRM de Ramón Oviedo (ACOMPAÑAR y la de `CRMPLNTDEF`) tienen que tener
  `COD_ENTIDAD_XDEF` nulo; queda una task de verificación en la base del cliente. Con `PRJ_FUTURO`, la
  plantilla real también activa los filtros fijos por plantilla (631, 615, 616) del SP, que hoy no se
  aplican en este formulario.

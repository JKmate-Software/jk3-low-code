# crm_cotizacion_productos/seleccion-plan-segun-adicionales Specification

## Purpose

Define a dónde lleva el botón "Seleccionar" de un plan cotizado en `abm/crm_cotizacion_productos` según la macro
`CRMPLNADI`, y qué datos deja en sesión para que `abm/crm_paso3` arme la venta sin pasar por adicionales.

## Requirements

### Requirement: Selección de plan con adicionales habilitados
Cuando la macro `CRMPLNADI` tiene `VALOR_BOOLEANO` verdadero, `seleccionarPlan(cod_configuracion)` SHALL navegar a
`/abm/crm_cotizacion_adicionales?cod_configuracion=<cod_configuracion>`, igual que antes de este cambio.

#### Scenario: Macro CRMPLNADI activa
- **WHEN** `CRMPLNADI` está activa y el usuario hace clic en "Seleccionar" de un plan cotizado
- **THEN** el navegador va a `/abm/crm_cotizacion_adicionales` con el `cod_configuracion` de ese plan

### Requirement: Selección de plan salteando adicionales
Cuando la macro `CRMPLNADI` no está activa, `seleccionarPlan(cod_configuracion)` SHALL ejecutar
`PROC_GET_DATOS_CONFIG_CRM` con `COD_CONFIGURACION = cod_configuracion`, SHALL guardar en sesión
`planSeleccionado` y `grupoFamiliarDatos` con la misma estructura que guarda `crm_cotizacion_adicionales`, y recién
después SHALL navegar a `/abm/crm_paso3`:
- `planSeleccionado`: `{ cod_configuracion, cod_Plantilla (COD_PLANTILLA), codModalidadCobranza
  (COD_MODALIDAD_COBRANZA), codMoneda (COD_MONEDA), monto_plan (IMPORTE), nombre_plan (DESCRIPCION_PRODUCTO),
  cod_producto (COD_PRODUCTO) }`, tomado de la primera fila;
- `grupoFamiliarDatos`: un elemento por fila, `{ orden (ORDEN), codigoParentesco (COD_CATEGORIA_AFILIADO),
  parentesco (PARENTESCO), nacimiento (FECHA_NACIMIENTO en formato MM-DD-YYYY), edad (EDAD) }`.

#### Scenario: Macro CRMPLNADI apagada
- **WHEN** `CRMPLNADI` no está activa y el usuario hace clic en "Seleccionar" de un plan cotizado
- **THEN** el navegador va a `/abm/crm_paso3` y paso3 muestra el contrato `#<cod_configuracion>`, el nombre del
  plan y el monto de ese plan

#### Scenario: Grupo familiar en paso3
- **WHEN** `CRMPLNADI` no está activa y se cotizó con titular más uno o más integrantes
- **THEN** `grupoFamiliarDatos` tiene un elemento por integrante cotizado y paso3 los muestra como al llegar desde
  adicionales

#### Scenario: Configuración sin datos
- **WHEN** `CRMPLNADI` no está activa y `PROC_GET_DATOS_CONFIG_CRM` no devuelve filas o falla
- **THEN** se muestra un aviso con `BSAlert`, no se guarda la sesión y no se navega a `/abm/crm_paso3`

# crm_cotizacion_productos/adicionales-segun-plan-titular Specification

## Purpose

Define qué adicionales individuales agrega automáticamente `PROC_ADD_CREMACION_ROVIEDO` a los integrantes de una
cotización, sin duplicar los que el plan del titular ya incluye.

## Requirements

### Requirement: Adicionales filtrados por el plan del titular
`PROC_ADD_CREMACION_ROVIEDO(COD_CONFIGURACION)` SHALL obtener el plan del titular de la cotización con
`PROC_GET_DATOS_TIT(COD_CONFIGURACION)` (columna `COD_PLAN_SERVICIO`) y SHALL pasarlo como `PCOD_PLAN_SERVICIO` a
`PROC_GET_ADIC_IND_DISP`. Los adicionales que `PLAN_SERV_SOC_PLAN_ADIC` asocia a ese plan MUST NOT insertarse vía
`PROC_INSERT_ADIC` para ningún cliente de `CONFIG_CUOTA_PER_CLI_TEMP` de la configuración.

#### Scenario: Titular con plan que ya incluye adicionales
- **WHEN** la cotización tiene un titular vigente en `CONFIG_CUOTA_PER_CLI_TEMP` (`FECHA_SALIDA IS NULL`, categoría
  de `CAT_AFILIADO` que contiene "TITULA") con un `COD_PLAN_SERVICIO` que tiene filas en `PLAN_SERV_SOC_PLAN_ADIC`
- **THEN** `PROC_ADD_CREMACION_ROVIEDO` no llama a `PROC_INSERT_ADIC` con ninguno de los
  `COD_PLAN_SERVICIO_SOC_ADIC` de ese plan, y sí con el resto de los planes que devuelve `PROC_GET_ADIC_IND_DISP`

#### Scenario: Titular con plan sin adicionales incluidos
- **WHEN** el plan del titular no tiene filas en `PLAN_SERV_SOC_PLAN_ADIC`
- **THEN** se insertan los mismos adicionales que antes del cambio

### Requirement: Sin titular se mantiene el comportamiento actual
Si `PROC_GET_DATOS_TIT` no devuelve `COD_PLAN_SERVICIO` (sin titular o titular sin plan),
`PROC_ADD_CREMACION_ROVIEDO` SHALL llamar a `PROC_GET_ADIC_IND_DISP` con `PCOD_PLAN_SERVICIO = NULL` y SHALL insertar
los mismos adicionales que antes del cambio, sin error.

#### Scenario: Cotización sin titular
- **WHEN** ningún integrante vigente de `CONFIG_CUOTA_PER_CLI_TEMP` de la configuración tiene categoría titular
- **THEN** `PROC_ADD_CREMACION_ROVIEDO` inserta todos los adicionales que devuelve
  `PROC_GET_ADIC_IND_DISP(COD_CONFIGURACION, NULL, CURRENT_DATE)` y devuelve `RESULTADO = 0`

### Requirement: Firma sin cambios
`PROC_ADD_CREMACION_ROVIEDO` MUST conservar su entrada (`COD_CONFIGURACION INTEGER`) y su salida (`RESULTADO INTEGER`,
`MENSAJE VARCHAR(300)`), de modo que el webservice `PROC_ADD_CREMACION_ROVIEDO` del formulario
`abm/crm_cotizacion_productos` siga funcionando sin modificaciones.

#### Scenario: Llamada desde el webservice
- **WHEN** el formulario `abm/crm_cotizacion_productos` ejecuta el webservice `PROC_ADD_CREMACION_ROVIEDO` con
  `@COD_CONFIGURACION`
- **THEN** el SP responde con las mismas columnas que antes del cambio

**Tarea JKmate:** #6326 -- Bloquear cambio de NIT y alertar cambio de nombre en clientes con factura electrónica emitida (trigger CLIENTES + Clientes / Resumido / Actualizar)
**Ticket JKmate:** #74936 -- Corrección de terceros a comprobantes de facturación en conciliación de terceros

# Proposal

## Why

En la conciliación de terceros DIAN vs JakeMate de Protección Plenitud aparecen diferencias porque se modifican el NIT y el nombre de clientes que ya tienen facturas electrónicas informadas a la DIAN. En Plenitud, `TR_CLIENTES_AU_DOCUMENTO` reescribe `DET_ASIENTOS.NRO_DOCUMENTO_CALC` de todos los asientos históricos del cliente cuando cambia `NRO_DOCUMENTO` o `CUIT`. Además, `COMPROBANTES` muchas veces no guarda una copia del nombre ni del documento. Resultado: lo que muestra JakeMate deja de coincidir con lo que se informó.

## What Changes

- **Trigger nuevo `TR_CLIENTES_BU_NIT_FE`** (BEFORE UPDATE sobre `CLIENTES`): rechaza el cambio de `NRO_DOCUMENTO` o `CUIT` si el cliente tiene al menos una factura electrónica emitida. Cubre cualquier formulario o proceso. El control solo actúa con el precompilador `PRJ_PLENITUD` activo (`PROC_EXISTE_PRECOMPILADOR`); en el resto de las bases deja pasar el UPDATE.
- **SP nuevo `PRV_GET_CLIENTE_TIENE_FE`** (privado): concentra el criterio "tiene FE emitida". Lo usan el trigger y el SP público.
- **SP nuevo `PROC_VAL_CLIENTE_TIENE_FE`** (público) + webservice homónimo: expone el criterio a los formularios.
- **Alerta de confirmación** (no bloqueante) en `onBeforeUpdateRecord` de Clientes, Clientes Resumido y Clientes Actualizar: se muestra cuando el precompilador `PRJ_PLENITUD` está activo (`existePrecompilador("PRJ_PLENITUD")`), cambió cualquier componente del nombre (`APELLIDO_SOLO`, `APELLIDO_MATERNO_SOLO`, `NOMBRE_SOLO`, `NOMBRE_SOLO_DOS`) y el cliente tiene FE emitida.
- `TR_CLIENTES_AU_DOCUMENTO` no se toca: sigue propagando el documento para clientes sin FE (comportamiento esperado).

Fuera de alcance: Clientes CRM (otra tarea, DMEDINA, que reutiliza `PROC_VAL_CLIENTE_TIENE_FE`), corrección de las diferencias históricas con la DIAN, alta de clientes y cambios en otros datos del cliente.

## Capabilities

### New Capabilities
- `clientes/proteccion-identidad-cliente-facturado`: bloqueo del cambio de NIT y alerta por cambio de nombre en clientes con factura electrónica emitida.

### Modified Capabilities
- (ninguna)

## Impact

- **Formularios afectados:**
  - Clientes (`COD_PROCESO_SISTEMA` 1111111486): se modifica `FORM_ONBEFOREUPDATERECORD` (existe), más `FORM_SCRIPTS`/`FORM_ONLOADRECORD` para guardar los valores originales del nombre. No está montado en esta instancia: hay que tomarlo (`tomar_formulario_inspeccion`) antes de implementar.
  - Clientes Resumido (1000110360, `JK3-ADA/Forms/1000110360-clientes_resumido/`): se modifican `eventos/1000110360-FORM_ONBEFOREUPDATERECORD.js`, `FORM_SCRIPTS` y `FORM_ONLOADRECORD`.
  - Clientes Actualizar (1121910284): no tiene `onBeforeUpdateRecord`, se crea con `crear_evento_formulario`. No está montado: hay que tomarlo.
- **Tools MCP:** `tomar_formulario_inspeccion`, `crear_webservice_desde_procedure` (crea `PROC_VAL_CLIENTE_TIENE_FE` y lo linkea), `linkear_webservice_formulario` (los otros dos formularios), `crear_evento_formulario` (Clientes Actualizar), `compilar_y_previsualizar`.
- **Base de datos (sin cambios de esquema de tablas):** objetos nuevos, en `db-scripts/clientes/pendientes/`:
  - `01-prv_get_cliente_tiene_fe.sql`: `PRV_GET_CLIENTE_TIENE_FE`, `PROC_VAL_CLIENTE_TIENE_FE`.
  - `02-tr_clientes_bu_nit_fe.sql`: excepción `EX_CLIENTE_NIT_CON_FE` y trigger `TR_CLIENTES_BU_NIT_FE`.
  - No se modifica ningún SP, webservice, browser ni reporte existente (no aplica `JKMT_DONDE_SE_USA`).
- **Comportamiento según la base:** el trigger y los eventos se instalan en todas las bases, pero solo actúan con `PRJ_PLENITUD` activo. El trigger corre en cada UPDATE de `CLIENTES`: primero compara el NIT en memoria y, solo si cambió, consulta el precompilador y después si hay FE. La alerta del nombre tampoco consulta nada sin `PRJ_PLENITUD`. En una base con `PRJ_PLENITUD`, cualquier proceso masivo que cambie el NIT de un cliente facturado va a fallar: es el comportamiento buscado.
- **Dependencias nuevas a declarar** (`dependencias/dependencias.json` de cada formulario): webservice `PROC_VAL_CLIENTE_TIENE_FE`.

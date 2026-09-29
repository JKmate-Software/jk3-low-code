## Why

El Excel que exporta `abm/saldos_favor_clientes` (Saldos a Favor Clientes, módulo Ventas) no dice si
el cliente sigue activo, y el usuario tiene que cruzar cada cliente a mano contra *Generación de
servicios sociales* para saber si sus solicitudes están "Activa" o "Retirada". El cliente pidió
sumar ese dato como columna del reporte y definió el criterio (pedido sin ticket, confirmado con el
cliente el 25/09/2026).

## What Changes

- `PROC_SALDOS_FAVOR` devuelve un campo nuevo `ESTADO_CLIENTE` por fila, calculado a partir del
  "Estado Deuda" de las solicitudes de servicios sociales del cliente
  (`CONFIG_CUOTAS_PERIODICAS.COD_ESTADO_DEUDA` → `ESTADOS_DEUDAS`):
  - `ACTIVO` si al menos una solicitud del cliente está en un estado activo.
  - `INACTIVO` si tiene solicitudes y todas están en estados no activos (Retirada/baja).
  - Vacío si el cliente no tiene ninguna solicitud de servicios sociales.
- El Excel que genera `btnExportar` (`BTNEXPORTAR_CLICK` → `generateAsExcel`) incluye la columna
  `ESTADO_CLIENTE`. No cambia el código JS: `generateAsExcel` vuelca todas las claves que devuelve
  el webservice.
- No cambia la grilla `grillaSaldos`: el campo llega pero no se muestra en pantalla.

## Capabilities

### New Capabilities
- `saldos_favor_clientes/exportacion-saldos-favor-clientes`: contenido del Excel de saldos a favor de
  clientes, incluido el estado ACTIVO/INACTIVO del cliente según sus solicitudes de servicios
  sociales.

### Modified Capabilities
<!-- Ninguna: no hay spec previa de saldos_favor_clientes en openspec/specs/. -->

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/111741628-saldos_favor_clientes/` sin cambios de
  código. `eventos/111741628-1117411095-BTNEXPORTAR_CLICK.js` y `eventos/111741628-FORM_SCRIPTS.js`
  (`generateAsExcel`) toman el campo nuevo sin tocarlos.
- **Tools MCP para cambio estructural:** ninguna. No se agregan controles, columnas de grilla ni
  eventos, así que no hace falta `compilar_y_previsualizar`.
- **Cambios de BD:** `CREATE OR ALTER PROCEDURE PROC_SALDOS_FAVOR` con un campo nuevo en `RETURNS`
  (`ESTADO_CLIENTE VARCHAR(10)`), vía script en
  `db-scripts/saldos_favor_clientes/pendientes/rg-saldos-favor-estado-cliente.sql`, aplicado solo con
  confirmación del desarrollador. Sin cambios de esquema de tablas. El webservice `PROC_SALDOS_FAVOR`
  (`DATASET_SQL`, `SELECT * FROM PROC_SALDOS_FAVOR(@FECHA_DESDE, @FECHA_HASTA)`) no requiere cambios.
- **Impacto en otros consumidores:** `JKMT_DONDE_SE_USA('PROC_SALDOS_FAVOR', …)` muestra solo
  `abm/saldos_favor_clientes` (`btnConsultar` y `btnExportar`).
- **Dependencias nuevas en `dependencias.json`:** ninguna.

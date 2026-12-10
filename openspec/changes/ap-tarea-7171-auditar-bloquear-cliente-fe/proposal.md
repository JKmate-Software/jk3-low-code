**Tarea JKmate:** #7171 -- Auditar y bloquear cambios de cliente en comprobantes con factura electrónica aprobada (Plenitud)

# Proposal

## Why

En Plenitud se cambió el cliente de la factura M-0014-00006586 (talonario 55) después de que se presentó a la DIAN, y la base quedó inconsistente con lo informado. No quedó rastro de quién lo hizo ni cuándo. Además, nada impide repetirlo:

- `COMPROBANTES` no tiene auditoría de cliente: `TR_COMPROBANTES_UPD` solo completa `FECHA_HORA_CARGA`, `HIST_CAMBIOS_COMPROBANTES` registra cambios de estado (anulación e impresión fiscal) y `HIST_CAMBIOS_MEDIOS_COBROS` registra cambios de zona y de medio.
- Ningún control de base frena el cambio de cliente de una FE ya presentada.

## What Changes

- **Historial de cambios de cliente** (tabla nueva `HIST_CAMBIOS_CLI_REGISTROS`): una fila por campo cambiado, con la tabla, la clave del registro, el valor anterior y el nuevo, fecha y hora, usuario de base, usuario del sistema (si la sesión lo informa), IP, máquina, proceso cliente, transacción y conexión.
- **Triggers AFTER UPDATE** que alimentan el historial:
  - `COMPROBANTES`: `COD_CLIENTE` y los datos del cliente copiados en el comprobante (`CLIENTE`, `NRO_DOCUMENTO`, `CUIT`, `CUIT2`, `DIRECCION`, `LOCALIDAD`, `COD_LOCALIDAD`, `TELEFONO`, `EMAIL`, `CATEGORIA_IVA`).
  - `CREDITOS.COD_CLIENTE`.
  - `MEDIOS_COBROS.COD_CLIENTE`.
  - Se instalan en todas las bases y auditan cualquier camino: formularios, Delphi, SP o SQL manual.
- **Bloqueo** (trigger BEFORE UPDATE `TR_COMPROBANTES_BU_CLI_FE`, excepción `EX_COMP_CLIENTE_FE_PRESENTADA`), solo con el precompilador `PRJ_PLENITUD`. Rechaza en una FE presentada a la DIAN (fila en `COMPROBANTES_FE_GEN_COL` con `XML_GENERADO = 1`):
  - el cambio de `NRO_DOCUMENTO` o `CUIT` del comprobante;
  - el cambio de `COD_CLIENTE` hacia un cliente con otro NIT.
  - Si el cliente nuevo tiene el mismo NIT, como al unir clientes repetidos, el cambio se permite y queda auditado.
  - El mensaje indica que corresponde emitir una nota crédito y una factura nueva.
- **Procesos que hoy cambian el cliente**: quedan relevados en `design.md`, con su convivencia con el bloqueo. No se modifican.

Fuera de alcance:

- La corrección de la factura M-0014-00006586: tiene su script aparte, `plenitud-fix-M-0014-00006586.sql`.
- La nota crédito o la factura nueva para ese caso.
- La auditoría de otros campos de `COMPROBANTES`.
- Una pantalla de consulta del historial.
- Informar el usuario del sistema desde la app: hoy ningún proceso lo publica en la sesión; queda preparado.

## Capabilities

### New Capabilities

- `comprobantes/auditoria-cambio-cliente`: historial de los cambios de cliente en comprobantes, créditos y medios de cobro.
- `comprobantes/proteccion-cliente-fe-presentada`: bloqueo del cambio de cliente o documento en un comprobante electrónico ya presentado a la DIAN.

### Modified Capabilities

- (ninguna)

## Impact

- **Formularios afectados:** ninguno. No hay cambios de controles, eventos ni webservices.
  - El bloqueo se ve como un error al grabar en cualquier pantalla que cambie el cliente o el documento de una FE presentada, por ejemplo el cambio de datos del cliente de `abm/imputyfacturacion` (`PROC_UPD_DTS_CLIENTE_COMPRO`). El framework lo muestra con el mensaje de la excepción.
- **Tools MCP:** ninguna estructural. Se usan `firebird-desarrollo` (`execute-query`) para aplicar los scripts y verificar, y `extract_ddl`/`get_dependencies` de `jk3-DESARROLLO` para controlar.
- **Base de datos:** solo objetos nuevos; no se modifica ningún objeto existente. Scripts en `db-scripts/comprobantes/pendientes/`:
  - `01-hist-cambios-cli-registros.sql`: generador, tabla, índices y `PRV_INS_HIST_CAMBIO_CLI_REG`.
  - `02-triggers-auditoria-cliente.sql`: `TR_COMPROBANTES_AU_HIST_CLI`, `TR_CREDITOS_AU_HIST_CLI` y `TR_MEDIOS_COBROS_AU_HIST_CLI`.
  - `03-bloqueo-cliente-fe-presentada.sql`: `EX_COMP_CLIENTE_FE_PRESENTADA`, `PRV_GET_COMP_FE_PRESENTADA` y `TR_COMPROBANTES_BU_CLI_FE`.
  - Datos de prueba: `db-scripts/comprobantes/datos-prueba/fe-presentada-prueba.sql`.
  - No aplica `JKMT_DONDE_SE_USA`: no se modifica ningún SP, webservice, browser ni reporte.
- **Procesos existentes alcanzados por los triggers nuevos** (no se modifican; se ven afectados por el bloqueo o generan filas de auditoría):
  - `UNIR_CLIENTE_REPETIDO` (riesgo MEDIO): genera una fila por comprobante, crédito y medio de cobro reasignado. Falla si el cliente eliminado tiene una FE presentada y su NIT difiere del cliente que queda.
  - `PROC_UPD_DTS_CLIENTE_COMPRO` (riesgo MEDIO): falla si cambia el documento de una FE presentada. El nombre y la dirección se siguen pudiendo cambiar, y quedan auditados.
  - `JKMT_CAMBIO_CLIENTES_PAGO`, `PROC_UPDATE_CLIENTE_CREDITOS` (riesgo BAJO): solo se auditan. Los recibos no generan FE.
  - Procesos masivos de `COMPROBANTES` (riesgo BAJO): el costo del trigger es una comparación en memoria y solo inserta o consulta cuando cambió un campo auditado.
- **Dependencias nuevas a declarar en `dependencias.json`:** ninguna.

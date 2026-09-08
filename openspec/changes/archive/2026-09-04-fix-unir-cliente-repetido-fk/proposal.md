**Tarea JKmate:** #5897 -- Corregir UNIR_CLIENTE_REPETIDO: falta reasignar CONTRATOS_FIRMAS e HIST_CAMBIOS_CLIENTE al unir clientes duplicados
**Ticket JKmate:** #74485 -- NO SE PUEDE UNIR CLIENTES EN JM3

## Why

En la base de **La Naturaleza - Paviotti SA**, el procedure `UNIR_CLIENTE_REPETIDO` falla con violación de la FK `FK_CONTRATOS_FIRMAS1` (RESTRICT) al unir clientes duplicados, porque nunca reasigna las filas de `CONTRATOS_FIRMAS` del cliente que se elimina hacia el cliente que queda. Hoy el formulario `abm/unir_clientes_repetidos` queda bloqueado para cualquier par de clientes que tenga firmas de contrato asociadas (caso real: cliente 40745 hacia 45895).

Verificado además (`get_constraints` sobre la base real) que `HIST_CAMBIOS_CLIENTE` tiene su FK hacia `CLIENTES` en `CASCADE`, no `RESTRICT`: **no** produce el mismo error de violación, pero sin reasignarla explícitamente el historial de cambios del cliente eliminado se pierde por cascada en lugar de conservarse en el cliente que queda — un problema de pérdida silenciosa de datos, no de bloqueo.

## What Changes

- Agregar en `UNIR_CLIENTE_REPETIDO`, antes del `DELETE FROM CLIENTES`, el manejo de `CONTRATOS_FIRMAS` con el patrón UPDATE-con-NOT-EXISTS + DELETE del remanente (mismo patrón ya usado en el proc para `CONTRATOS_CLIENTES`), comparando por `(COD_CONTRATO, COD_CLIENTE)` — la tabla tiene PK compuesta por esas dos columnas, así que un UPDATE simple podría romperla si ambos clientes comparten un mismo contrato.
- Agregar un UPDATE simple de `COD_CLIENTE` en `HIST_CAMBIOS_CLIENTE` (sin PK/UNIQUE propia, solo FK `CASCADE` hacia `CLIENTES`) para preservar el historial en vez de perderlo por cascada.
- No se toca ninguna otra tabla de las ya cubiertas por el proc, ni se audita el resto de tablas con FK activa a `CLIENTES` (deuda técnica más amplia, fuera de alcance).

## Capabilities

### New Capabilities
- `unir_clientes_repetidos/integridad-referencial-al-unir-clientes`: al unir dos clientes duplicados, el proceso debe reasignar (o descartar sin conflicto) las filas de `CONTRATOS_FIRMAS` e `HIST_CAMBIOS_CLIENTE` del cliente eliminado, de forma que el `DELETE` final del cliente duplicado no viole ninguna FK.

### Modified Capabilities
(ninguna — no existe spec previo para este formulario)

## Impact

- **Base/cliente afectado**: La Naturaleza - Paviotti SA. El procedure `UNIR_CLIENTE_REPETIDO` es una versión particular de este cliente (bastante distinta y más extensa que la de la instancia `DESARROLLO`), así que el script de BD (ver abajo) es específico de esta instalación, no genérico para todos los clientes.
- **Código/formulario afectado**: `UNIR_CLIENTE_REPETIDO(COD_CLIENTE_ELIMINA INTEGER, COD_CLIENTE_QUEDA INTEGER)`, procedure Firebird consumido por el formulario `abm/unir_clientes_repetidos` (módulo Ventas). No se modifica el formulario en sí (sin cambios de UI/layout, sin tools MCP de estructura).
- **Tools MCP**: ninguna — el cambio es exclusivamente SQL sobre el procedure, no toca controles/eventos del formulario.
- **Cambios de BD**: sí — `ALTER PROCEDURE UNIR_CLIENTE_REPETIDO`. El script se escribe en `db-scripts/unir_clientes_repetidos/pendientes/` y requiere confirmación explícita del desarrollador antes de aplicarse (ver `db-scripts/README.md`).
- **Dependencias nuevas**: ninguna — no se agrega ningún webservice/browser/reporte nuevo a `dependencias/dependencias.json`.
- **Impacto en consumidores existentes** (`JKMT_DONDE_SE_USA('UNIR_CLIENTE_REPETIDO', NULL, NULL, NULL)`, 1 consumidor encontrado): `abm/unir_clientes_repetidos` (webservice `UNIR_CLIENTE_REPETIDO`, `FORM_SCRIPTS`) — riesgo MEDIO: cambia solo lógica interna, misma firma (`COD_CLIENTE_ELIMINA`, `COD_CLIENTE_QUEDA`, sin campos de salida).

**Tarea JKmate:** #6883 -- Permitir RFC genérico XEXX010101000 repetido en proveedores (PRJ_MEXICO)

# Proposal

## Why

En el ABM de Proveedores (México) no se puede grabar más de un proveedor con el RFC genérico para
residentes en el extranjero `XEXX010101000`: la validación de duplicados lo rechaza con "Ya existe
un proveedor con el mismo NIT o nro de documento". Ese RFC lo comparten por definición todos los
proveedores extranjeros, igual que `XAXX010101000` (genérico nacional), que ya está exceptuado.

## What Changes

- `PROC_VALIDAR_INSERT_PROVEEDORES` pasa a tratar `XEXX010101000` como RFC genérico que puede
  repetirse, igual que `XAXX010101000` (condición `IN ('XAXX010101000', 'XEXX010101000')`).
- Sin cambios en la firma del SP, en el formulario ni en sus eventos.

## Capabilities

### New Capabilities
- `proveedores/validacion-duplicados`: regla de unicidad de documento / CUIT-RFC al dar de alta o
  modificar un proveedor, con las excepciones de RFC genéricos.

### Modified Capabilities
(ninguna)

## Impact

- **Formulario**: `JK3-ADA/Forms/1111111647-proveedores/` (`abm/proveedores`) — sin cambios. Sus
  eventos `FORM_ONBEFOREINSERTRECORD` y `FORM_ONBEFOREUPDATERECORD` ya llaman al webservice
  `PROC_VALIDAR_INSERT_PROVEEDORES` y no se tocan.
- **Tools MCP de estructura**: ninguna (no hay controles, columnas ni eventos nuevos o modificados).
- **Base de datos**: `CREATE OR ALTER PROCEDURE PROC_VALIDAR_INSERT_PROVEEDORES` (solo lógica
  interna, misma firma). Sin cambios de esquema: `PROVEEDORES` no tiene restricción UNIQUE sobre
  `CUIT`. Script en `db-scripts/proveedores/pendientes/`, respaldo en `rollback/`.
- **Consumidores (`JKMT_DONDE_SE_USA`)**:
  - `abm/proveedores` (riesgo MEDIO): `FORM_ONBEFOREINSERTRECORD` usa `PROC_VALIDAR_INSERT_PROVEEDORES`,
    que cambia solo su lógica interna (misma firma).
  - `abm/proveedores` (riesgo MEDIO): `FORM_ONBEFOREUPDATERECORD`, ídem.
- **Alcance por cliente**: el SP no distingue precompilador; la excepción aplica en cualquier base.
  En la práctica solo afecta a clientes con RFC mexicano (PRJ_MEXICO): el valor `XEXX010101000` no es
  un CUIT/NIT válido en otros países.
- **Dependencias nuevas** (`dependencias.json`): ninguna.

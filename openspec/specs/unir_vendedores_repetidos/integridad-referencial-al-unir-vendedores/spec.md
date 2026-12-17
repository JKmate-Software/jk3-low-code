# integridad-referencial-al-unir-vendedores Specification

## Purpose

Garantiza que al unir dos vendedores duplicados con `UNIR_VENDEDORES` los datos del vendedor eliminado pasen al que queda, para que el borrado no falle por claves foráneas y la unión quede registrada.

## Requirements

### Requirement: Reasignación de CALL_CENTER_LLAMADAS_ARTICULOS
Al ejecutar `UNIR_VENDEDORES(VEND_ELIMINAR, VEND_QUEDA)`, el sistema SHALL reasignar a `VEND_QUEDA` toda fila de `CALL_CENTER_LLAMADAS_ARTICULOS` cuyo `COD_VENDEDOR` sea `VEND_ELIMINAR`, antes de eliminar el vendedor.

#### Scenario: El vendedor eliminado tiene llamadas de call center
- **WHEN** en Tepic se ejecuta `UNIR_VENDEDORES(1380, 1000255)` y `CALL_CENTER_LLAMADAS_ARTICULOS` tiene 47 filas con `COD_VENDEDOR = 1380`
- **THEN** esas 47 filas quedan con `COD_VENDEDOR = 1000255`, no se viola `FK_CALL_CENTER_VENDEDOR` y 1380 deja de existir en `VENDEDOR`

#### Scenario: El vendedor eliminado no tiene llamadas de call center
- **WHEN** se ejecuta `UNIR_VENDEDORES(VEND_ELIMINAR, VEND_QUEDA)` y `CALL_CENTER_LLAMADAS_ARTICULOS` no tiene filas de `VEND_ELIMINAR`
- **THEN** la unión termina sin error y no se modifica ninguna fila de `CALL_CENTER_LLAMADAS_ARTICULOS`

### Requirement: Historial de la unión
Al ejecutar `UNIR_VENDEDORES(VEND_ELIMINAR, VEND_QUEDA)`, el sistema SHALL registrar el par de vendedores en `HIST_UNION_VEND` y una copia de los datos de `VEND_ELIMINAR` en `HIST_TEMP_VENDEDOR` antes de eliminarlo.

#### Scenario: Unión con datos completos
- **WHEN** se ejecuta `UNIR_VENDEDORES(VEND_ELIMINAR, VEND_QUEDA)` y la unión termina sin error
- **THEN** `HIST_UNION_VEND` tiene una fila con `COD_VENDEDOR_QUEDA = VEND_QUEDA` y `COD_VENDEDOR_ELIMINA = VEND_ELIMINAR`, y `HIST_TEMP_VENDEDOR` una fila con `COD_VENDEDOR = VEND_ELIMINAR`

#### Scenario: Vendedor con porcentajes en NULL en DESARROLLO
- **WHEN** en DESARROLLO se une un vendedor con `PORCENTAJE_COMISION_EMP`, `PORCENTAJE_COMISION_EMP_ASIS` o `PORCENTAJE_RENOVACION` en NULL
- **THEN** la fila se guarda en `HIST_TEMP_VENDEDOR` con esos valores en NULL y la unión no falla

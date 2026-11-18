**Tarea JKmate:** #6415 -- Cuentas Fondos: combos de cuentas muestran código + descripción y ordenan por descripción
**Ticket JKmate:** #74543 -- Ajuste en formulario creación cuentas fondos

## Why

Al crear una cuenta de fondos, Plenitud necesita elegir la cuenta contable o de fondos por su código, no solo por su nombre (ticket #74543). Hoy los combos de cuentas del formulario muestran solo `DESCRIPCION` y la búsqueda filtra sobre ese texto, así que escribir un código no encuentra nada. Además, las opciones no tienen un orden explícito.

## What Changes

- 3 combos de cuentas de `abm/cuentas_fondos` pasan a mostrar "código, descripción" (`CAMPO_DESC_DATASET = CODIGO_DESCRIPCION`), con lo que se puede buscar tanto por código como por nombre:
  - `COD_CUENTA_CONTABLE` (Imputación contable) → `PROC_GET_CUENTAS`.
  - `COD_CUENTA_FONDO` (Imputación de Fondos) → `PROC_GET_CUENTAS_FONDOS`.
  - Columna `CONTROL_GRID_100842081_8` (Cuenta Dep.) de la grilla de usuarios `CONTROL_FORM_100842081` → `PROC_GET_CUENTAS_FONDOS`.
- El `DATASET` de esos 3 combos y del combo `CONTROL_FORM_100381551` (Imputación contable NIFF, `PROC_GET_CUENTAS_NIF`) agrega `ORDER BY DESCRIPCION`.
- `CONTROL_FORM_100381551` sigue mostrando y buscando solo por `DESCRIPCION`: `PROC_GET_CUENTAS_NIF` no devuelve `CODIGO_DESCRIPCION` (solo `COD_CUENTA_NIF` y `DESCRIPCION`, aunque la tabla `CUENTAS_NIF` lo tiene), y los SP están fuera de alcance de la tarea. La tarea partía del supuesto de que los 3 SP ya lo devolvían; ante el hallazgo, APELAEZ decidió dejar el combo NIF solo ordenado (2026-10-21).
- El valor que se graba no cambia: sigue siendo la clave (`COD_CUENTA` / `COD_CUENTA_NIF`).

## Capabilities

### New Capabilities
- `cuentas_fondos/seleccion-cuentas-por-codigo`: cómo se muestran, buscan y ordenan las cuentas contables, NIF y de fondos en los combos del ABM de cuentas de fondos.

### Modified Capabilities
<!-- Ninguna: no hay spec previa de cuentas_fondos. -->

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/100385028-cuentas_fondos/` (`abm/cuentas_fondos`). Hoy no está montado en esta instancia: hay que tomarlo antes de implementar.
- **Tools MCP**: `modificar_control` (`COD_CUENTA_CONTABLE`, `COD_CUENTA_FONDO`, `CONTROL_FORM_100381551`), `modificar_columna_grilla` (`CONTROL_GRID_100842081_8`), `compilar_y_previsualizar`. Eventos: sin cambios (`FORM_SCRIPTS` solo lee `.val()` de estos controles).
- **Cambios de BD**: ninguno. Sin cambios de esquema ni de SP (`PROC_GET_CUENTAS`, `PROC_GET_CUENTAS_FONDOS` y `PROC_GET_CUENTAS_NIF` se usan tal como están).
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna (los combos leen el SP por `DATASET`, no por webservice).
- **Plenitud**: el formulario hay que llevarlo a esa base; antes, comparar los DATASET de los 4 combos con su versión allí (no hay copia en `databases/plenitud` ni MCP `firebird-plenitud` disponible en esta sesión).

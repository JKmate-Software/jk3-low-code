**Ticket JKmate:** #74617 -- Ajuste a formulario de renovaciones

## Why

Plenitud (`PRJ_PLENITUD`) renueva en forma masiva los contratos de "Vencimiento 1" y "Vencimiento 4" desde
`abm/actualizacionImporteSolicitudesPlanes`, pero el filtro `selectTiposVencimientos` admite un solo tipo: para
trabajar los dos hay que hacer dos corridas, o dejar el filtro vacío y cargar todos los tipos (la mayoría no se
renueva). El cliente pidió poder elegir los dos a la vez; aclaró (10/12/2026) que las reglas que había mencionado
ya no van.

## What Changes

- `selectTiposVencimientos` sigue siendo de selección simple y ofrece todos los tipos de vencimiento, más una
  opción nueva "Vencimientos 1 y 4", primera de la lista, solo con `PRJ_PLENITUD`. Su clave es el valor especial
  `-14`, que representa los tipos 1 y 4 (comentado así en todo lugar donde se use).
- Procedure y webservice nuevos `PROC_GET_TIPOS_VENC_ACT_IMP` como dataset del control. `PROC_GET_TIPOS_VENCIMIENTOS`
  no se toca: lo usan otros cinco formularios, algunos de ABM, donde la opción especial no debe aparecer.
- `LLENAR_TABLA_TEMP_VAR_SS_JK3`: con `COD_TIPO_VENCIMIENTO = -14` carga las configuraciones cuyo contrato tiene
  tipo de vencimiento 1 o 4, en las cuatro ramas de carga. Las configuraciones sin contrato no entran (mismo criterio
  que hoy al elegir "Vencimiento 1"). Con cualquier otro valor se comporta igual que hoy. Misma firma.
- Sin cambios en el JS del formulario: el valor viaja por `actualizarTablaTemporal()` como cualquier tipo.
- Sin cambios en la grabación (`PROC_GRABAR_ACTPREMAS_SS`): en Plenitud ya renueva solo los tipos 1 y 4.

## Capabilities

### New Capabilities
- `actualizacion_importe_solicitudes_planes/filtro-vencimientos-1-y-4`: opción "Vencimientos 1 y 4" en el filtro de
  tipo de vencimiento y carga de la tabla temporal con ambos tipos.

### Modified Capabilities
(ninguna)

## Impact

- **Código / formularios afectados:** `abm/actualizacionImporteSolicitudesPlanes` (1115810223), control
  `selectTiposVencimientos` (`COD_PROCESO_SISTEMA_CONTROL` 111749322, SELECTDATASET 17): cambia su `DATASET`. Sin
  cambios de JS.
- **Tools MCP para el cambio estructural:** `crear_webservice_desde_procedure` (crea y linkea
  `PROC_GET_TIPOS_VENC_ACT_IMP`), `modificar_control` sobre `selectTiposVencimientos` con `DATASET`,
  `CAMPO_CLAVE_DATASET` y `CAMPO_DESC_DATASET` juntos, `compilar_y_previsualizar`.
- **Cambios de BD** (scripts en `db-scripts/actualizacionImporteSolicitudesPlanes/`, partiendo de la versión de
  plenitud-test, que hoy coincide con DESARROLLO):
  - `CREATE OR ALTER PROCEDURE PROC_GET_TIPOS_VENC_ACT_IMP` (nuevo).
  - `CREATE OR ALTER PROCEDURE LLENAR_TABLA_TEMP_VAR_SS_JK3` (existente; respaldo en `rollback/`).
  - Sin cambios de esquema.
- **Consumidores del procedure modificado** (`JKMT_DONDE_SE_USA('LLENAR_TABLA_TEMP_VAR_SS_JK3', ...)`):
  - `abm/actualizacionImporteSolicitudesPlanes` (riesgo MEDIO): webservice `LLENAR_TABLA_TEMP_VAR_SS_JK3` desde
    `actualizarTablaTemporal()` en `FORM_SCRIPTS`. Cambio de lógica interna con la misma firma; solo cambia el
    resultado con el valor nuevo `-14`.
- **Dependencias nuevas en `dependencias.json`:** webservice `PROC_GET_TIPOS_VENC_ACT_IMP`.
- **Pruebas:** en plenitud-test (DESARROLLO no tiene tipo 4 ni la versión de `PROC_GRABAR_ACTPREMAS_SS` que
  renueva 1 y 4). Los scripts, el webservice y el formulario se publican ahí a mano por el desarrollador.

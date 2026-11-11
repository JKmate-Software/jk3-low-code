## Why

En el portal de autogestión `abm/lista_creditos` (111741681) la grilla `GRILLA_DATOS` lista créditos con
datos propios del crédito (`PROPUESTA.LEGAJO`, `CREDITOS.DESCRIPCION`, estado de deuda) y una columna de
selección que no tiene uso. El cliente tiene que ver sus contratos con los mismos datos que muestra el
resto del sistema (webservice `contratosClientesPar`): número de contrato, descripción y estado del contrato.

## What Changes

- La grilla pasa a mostrar **una fila por contrato** (antes: una fila por crédito activo).
- El universo sale de todos los créditos del cliente logueado (activos o no): por cada propuesta de
  esos créditos se listan todos sus contratos, incluidos los dados de baja, tomados de
  `PROC_CONTRATOS_CLIENTES_PAR` (SP del ws `contratosClientesPar`), sin repetir por cotitular.
- "Nro contrato" muestra `PROPUESTA` del ws (`LEGAJO / Cont: CONTRATO`), "Descripción" la
  `DESCRIPCION` del contrato y la tercera columna pasa a ser "Estado contrato" (`ESTADO_CONT`).
  **BREAKING** (solo para este formulario): el estado de deuda del crédito deja de mostrarse.
- El botón "Informe del credito" usa el crédito activo más reciente (`MAX(COD_CREDITO)`) de la
  propuesta del contrato o, si no tiene créditos activos, el más reciente de todos.
- Los créditos sin propuesta dejan de listarse.
- Se oculta la columna de selección (`SEL`) de la grilla con `FuncionesGrillas.ocultarSeleccion`.

## Capabilities

### New Capabilities
- `lista_creditos/listado-contratos-autogestion`: listado de contratos del cliente en el portal de
  autogestión, con sus datos de contrato y el acceso al informe de cuotas del crédito vigente.

### Modified Capabilities
<!-- ninguna: no existe spec previa del formulario -->

## Impact

- **Formulario**: `JK3-ADA/Forms/111741681-lista_creditos/`
  - Columnas de `GRILLA_DATOS` (control 1117411994): `CONTROL_GRID_1117411994_1` (`CAMPO` →
    `PROPUESTA`) y `CONTROL_GRID_1117411994_2` (`CAMPO` → `ESTADO_CONT`, `TITULO` → "Estado contrato").
  - Evento existente `eventos/111741681-FORM_ONLOAD.js`: llamada a
    `FuncionesGrillas.ocultarSeleccion("GRILLA_DATOS")` antes de `cargarDatosCliente()`.
- **Tools MCP**: `modificar_columna_grilla`, `compilar_y_previsualizar`. El JS se edita sobre el `.js`
  existente (evento ya creado).
- **Base de datos**: `CREATE OR ALTER` de `PROC_GET_CREDITOS_X_NRO_DOC` (cambia la firma de salida:
  salen `NRO_PROPUESTA` y `ESTADO_DEUDA`, entran `COD_CONTRATO`, `PROPUESTA` y `ESTADO_CONT`;
  `DESCRIPCION` pasa de `VARCHAR(50)` a `VARCHAR(100)`).
  Script: `db-scripts/lista_creditos/pendientes/proc-get-creditos-x-nro-doc-contratos.sql`; respaldo
  en `db-scripts/lista_creditos/rollback/proc-get-creditos-x-nro-doc-contratos-rollback.sql`.
  `PROC_CONTRATOS_CLIENTES_PAR` y el ws `contratosClientesPar` no se modifican (solo se consumen).
- **Consumidores** (`JKMT_DONDE_SE_USA`):
  - `PROC_GET_CREDITOS_X_NRO_DOC` → ws `PROC_GET_CREDITOS_X_NRO_DOC` → `abm/lista_creditos`
    `FORM_SCRIPTS` (riesgo ALTO por quitar/renombrar campos de salida; es el formulario de este
    change y se adapta en el mismo change). Sin otros consumidores.
  - El ws `PROC_GET_CREDITOS_X_NRO_DOC` usa `SELECT *`, así que no requiere cambios de SSQL ni de
    parámetros.
- **Dependencias**: sin dependencias nuevas en `dependencias.json` (el formulario no invoca
  `contratosClientesPar`; lo usa el SP).

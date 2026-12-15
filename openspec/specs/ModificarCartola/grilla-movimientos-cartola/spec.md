# ModificarCartola/grilla-movimientos-cartola Specification

## Purpose

Define qué datos muestra la grilla de movimientos de cartola (`GRILLA_CARATULA`) de una conciliación bancaria en Modificar Cartolas JK3 (`abm/ModificarCartola`), y cómo se eliminan esos movimientos (de a uno o todos), para que el usuario pueda revisarlos y depurar las cartolas importadas.

## Requirements

### Requirement: La grilla muestra el saldo de cada movimiento
Al seleccionar una conciliación en `ddlConciliaciones`, la grilla `GRILLA_CARATULA` SHALL mostrar una columna **Saldo** con el valor de `CARTOLAS_BANCOS.SALDO` de cada movimiento, devuelto por `PROC_GET_CARTOLAS_X_CONCILIA`. La columna SHALL ubicarse inmediatamente después de **Haber**, SHALL mostrarse con formato numérico con decimales y alineada a la derecha (clase `jk_Numero`), y MUST NOT ser editable.

#### Scenario: Movimiento con saldo cargado
- **WHEN** el usuario selecciona en `ddlConciliaciones` una conciliación cuyas filas de `CARTOLAS_BANCOS` tienen `SALDO` informado
- **THEN** cada fila de `GRILLA_CARATULA` muestra en la columna Saldo el valor de `CARTOLAS_BANCOS.SALDO` de ese movimiento, con decimales y alineado a la derecha

#### Scenario: Movimiento sin saldo
- **WHEN** una fila de `CARTOLAS_BANCOS` de la conciliación seleccionada tiene `SALDO` en `NULL`
- **THEN** la celda Saldo de esa fila queda vacía y el resto de la fila se muestra igual que antes

#### Scenario: Orden de columnas
- **WHEN** se carga la grilla `GRILLA_CARATULA`
- **THEN** las columnas aparecen en el orden Acción, Fecha, Debe, Haber, Saldo, Concepto, Estado, Cuenta Corriente, Tipo Movimiento, Serial, Nro. Folio, Cód. Mov. Banco, Permite Editar, N° Cartola, Glosa

### Requirement: La grilla muestra la glosa de cada movimiento
La columna **Glosa** de `GRILLA_CARATULA` SHALL mostrar el valor de `CARTOLAS_BANCOS.GLOSA` de cada movimiento, devuelto por `PROC_GET_CARTOLAS_X_CONCILIA`.

#### Scenario: Movimiento con glosa cargada
- **WHEN** el usuario selecciona una conciliación cuyas filas de `CARTOLAS_BANCOS` tienen `GLOSA` informada
- **THEN** cada fila de `GRILLA_CARATULA` muestra en la columna Glosa el valor de `CARTOLAS_BANCOS.GLOSA`

### Requirement: El resto del formulario no cambia
Agregar Saldo y Glosa MUST NOT alterar la carga de conciliaciones ni los totales `stCantidad`/`stTotalDebe`/`stTotalHaber`.

#### Scenario: Totales sin cambios
- **WHEN** se carga la grilla de una conciliación
- **THEN** `stCantidad`, `stTotalDebe` y `stTotalHaber` muestran la cantidad de filas y la suma de DEBE y HABER, igual que antes del cambio

### Requirement: Eliminar un movimiento de cartola
El botón Borrar de la columna Acción de `GRILLA_CARATULA` SHALL eliminar, tras confirmar, la fila de `CARTOLAS_BANCOS` de ese movimiento mediante `PROC_ELIMINAR_CARTOLA_BANCO`, que devuelve `RESULTADO`/`MENSAJE_ERROR`. El SP MUST NOT eliminar la cartola si tiene filas en `CARTOLAS_BANCOS_DET_CONCILIA` (está conciliada) o en `CARTOLAS_BANCOS_ARCHIVOS` (está vinculada a un archivo procesado): en ese caso devuelve `RESULTADO` 0 con el motivo en `MENSAJE_ERROR`, y el formulario lo muestra con `BSAlert`.

#### Scenario: Movimiento sin conciliar ni vincular
- **WHEN** el usuario borra un movimiento sin filas en `CARTOLAS_BANCOS_DET_CONCILIA` ni en `CARTOLAS_BANCOS_ARCHIVOS` y confirma
- **THEN** la fila se elimina de `CARTOLAS_BANCOS` y la grilla se recarga con los movimientos restantes, con Saldo, Glosa y totales actualizados

#### Scenario: Movimiento conciliado
- **WHEN** el usuario borra un movimiento que tiene filas en `CARTOLAS_BANCOS_DET_CONCILIA` y confirma
- **THEN** se muestra el mensaje "La cartola está conciliada y no se puede eliminar." y el movimiento sigue en `CARTOLAS_BANCOS` y en la grilla

#### Scenario: Movimiento vinculado a un archivo procesado
- **WHEN** el usuario borra un movimiento que tiene filas en `CARTOLAS_BANCOS_ARCHIVOS` y confirma
- **THEN** se muestra el mensaje "La cartola está vinculada a un archivo procesado y no se puede eliminar." y el movimiento sigue en `CARTOLAS_BANCOS` y en la grilla

### Requirement: Eliminar todos los movimientos de la conciliación
El botón Eliminar Todo (`CONTROL_FORM_11239854`) SHALL eliminar, tras confirmar, todas las cartolas de la conciliación seleccionada en `ddlConciliaciones` mediante `PROC_ELIMINAR_CARTOLA_BANCOS(COD_CONCILIACION_BANCARIA)`. El SP borra primero las filas de `CARTOLAS_BANCOS_DET_CONCILIA` de esas cartolas y después las de `CARTOLAS_BANCOS`. Si alguna cartola de la conciliación tiene filas en `CARTOLAS_BANCOS_ARCHIVOS`, el SP MUST NOT borrar nada y devuelve `RESULTADO` 0 con el motivo en `MENSAJE_ERROR`. El SP MUST NOT modificar `DET_CONCILIACIONES_BANCARIAS` ni `CARTOLAS_BANCOS_ARCHIVOS`.

#### Scenario: Conciliación sin cartolas vinculadas a archivos
- **WHEN** el usuario pulsa Eliminar Todo con una conciliación seleccionada cuyas cartolas no tienen filas en `CARTOLAS_BANCOS_ARCHIVOS`, y confirma
- **THEN** se eliminan las filas de `CARTOLAS_BANCOS_DET_CONCILIA` de esas cartolas y todas sus filas de `CARTOLAS_BANCOS`, la grilla se recarga vacía y `stCantidad` muestra 0

#### Scenario: Alguna cartola vinculada a un archivo procesado
- **WHEN** el usuario pulsa Eliminar Todo y alguna cartola de la conciliación tiene filas en `CARTOLAS_BANCOS_ARCHIVOS`, y confirma
- **THEN** se muestra un mensaje que indica cuántas cartolas están vinculadas a archivos procesados, y no se elimina ninguna fila de `CARTOLAS_BANCOS` ni de `CARTOLAS_BANCOS_DET_CONCILIA`

#### Scenario: Sin conciliación seleccionada
- **WHEN** el usuario pulsa Eliminar Todo sin conciliación seleccionada en `ddlConciliaciones`, y confirma
- **THEN** se muestra el mensaje "Debe seleccionar una conciliación." y no se elimina nada

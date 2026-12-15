# observaciones-movimiento Specification

## Purpose

Mostrar en `abm/ver_movimientos_fondos` la observación guardada en el movimiento de fondos
consultado (por ejemplo, el motivo de una reversión), como dato de solo lectura.

## Requirements

### Requirement: PROC_GET_MOV_FONDOS_X_CODIGO devuelve la observación
`PROC_GET_MOV_FONDOS_X_CODIGO` SHALL devolver un campo de salida `OBSERVACIONES` con el valor de
`MOVIMIENTOS_FONDOS.OBSERVACIONES` del movimiento consultado, sin quitar, renombrar ni cambiar el
tipo de los campos existentes.

#### Scenario: Movimiento con observación
- **WHEN** se ejecuta `SELECT * FROM PROC_GET_MOV_FONDOS_X_CODIGO(<cod>)` sobre una reversión
  grabada con observación "Cheque extraviado"
- **THEN** la fila devuelta trae `OBSERVACIONES = 'Cheque extraviado'` además de los campos actuales

### Requirement: El formulario muestra la observación en solo lectura
`cargarMovimientoFondo()` de `FORM_SCRIPTS` SHALL cargar `OBSERVACIONES` de la respuesta de
`getMovimientoFondosXCodigo` en el control de solo lectura `OBSERVACIONES_RESULT` (título
"Observaciones", dentro de `CONTROL_FORM_100843955` "Resultados de Búsqueda", al final). Si el
movimiento no tiene observación, el campo SHALL quedar vacío, sin mostrar "null" ni "undefined".

#### Scenario: Movimiento con observación
- **WHEN** el usuario consulta un movimiento cuya observación es "Cheque extraviado"
- **THEN** `OBSERVACIONES_RESULT` muestra "Cheque extraviado" y no es editable

#### Scenario: Movimiento sin observación
- **WHEN** el usuario consulta un movimiento con `OBSERVACIONES` NULL
- **THEN** `OBSERVACIONES_RESULT` queda vacío

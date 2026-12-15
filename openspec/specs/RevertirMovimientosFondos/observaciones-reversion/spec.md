# observaciones-reversion Specification

## Purpose

Registrar la observación que escribe el usuario al revertir un movimiento de fondos en
`abm/RevertirMovimientosFondos`, para que el motivo de la reversión quede asentado en el movimiento,
en el semi-movimiento y en el cheque reinsertado.

## Requirements

### Requirement: La observación se envía en cualquier instalación
La función `revertirMovimientoFondo()` de `FORM_SCRIPTS` SHALL enviar el contenido de
`txtObservaciones` como `POBSERVACIONES` al webservice `PROC_SET_REVERTIR_MOV_FONDO_JK3` cuando no
está vacío, exista o no el precompilador `PRJ_MEXICO`. Con `PRJ_MEXICO` SHALL seguir exigiendo
`selMotivoCancelacion` y enviando `PCOD_CFDI_MOTIVO_CANCEL_COMP`. Sin observación, `POBSERVACIONES`
SHALL omitirse (no se envía `null` explícito) y la observación sigue siendo opcional.

#### Scenario: Instalación sin PRJ_MEXICO con observación
- **WHEN** en una instalación sin `PRJ_MEXICO` el usuario escribe "Cheque extraviado" en
  `txtObservaciones` y revierte
- **THEN** `WebserviceJKMT.Ejecutar("PROC_SET_REVERTIR_MOV_FONDO_JK3", ...)` recibe
  `POBSERVACIONES = "Cheque extraviado"`

#### Scenario: Instalación con PRJ_MEXICO sin motivo de cancelación
- **WHEN** en una instalación con `PRJ_MEXICO` el usuario revierte sin elegir `selMotivoCancelacion`
- **THEN** se muestra "Debe seleccionar un motivo de cancelacion." y no se invoca el webservice

#### Scenario: Sin observación
- **WHEN** el usuario revierte con `txtObservaciones` vacío
- **THEN** el webservice se invoca sin `POBSERVACIONES` y no se le pide nada adicional al usuario

### Requirement: El movimiento de reversión guarda la observación
`PROC_SET_REVERTIR_MOV_FONDO_JK3` SHALL grabar `POBSERVACIONES` en `MOVIMIENTOS_FONDOS.OBSERVACIONES`
del movimiento de reversión que inserta, tanto con talonario (`COD_TALONARIO_ENTRA` informado) como
sin talonario. Una observación vacía o solo con espacios SHALL tratarse como NULL.

#### Scenario: Reversión con talonario y observación
- **WHEN** se revierte con `COD_TALONARIO_ENTRA` informado y `POBSERVACIONES = 'Cheque extraviado'`
- **THEN** el registro de `MOVIMIENTOS_FONDOS` con `COD_MOVIMIENTO_FONDO` devuelto por el SP tiene
  `OBSERVACIONES = 'Cheque extraviado'`

#### Scenario: Reversión sin talonario y observación
- **WHEN** se revierte con `NRO_COMPROBANTE_FONDO_ENTRA` (sin talonario) y `POBSERVACIONES = 'Error de carga'`
- **THEN** el movimiento de reversión en `MOVIMIENTOS_FONDOS` tiene `OBSERVACIONES = 'Error de carga'`

#### Scenario: Observación en blanco
- **WHEN** se revierte con `POBSERVACIONES = '   '` o NULL
- **THEN** el movimiento de reversión queda con `OBSERVACIONES` NULL

### Requirement: Al anular el cheque, el semi-movimiento y el cheque reinsertado llevan la observación
Con `ANULAR_CHEQUE = 1`, `PROC_SET_REVERTIR_MOV_FONDO_JK3` SHALL grabar `POBSERVACIONES` en
`SEMI_MOVIMIENTOS_FONDOS.OBSERVACIONES` del movimiento original, y el cheque reinsertado en `CHEQUES`
SHALL quedar con `OBSERVACIONES = <observación previa del cheque> || ' - ' || <POBSERVACIONES>`, o
solo `<POBSERVACIONES>` si el cheque no tenía observación previa. Sin observación, el cheque
reinsertado SHALL conservar el texto actual (`<observación previa> - ` + `' Reinsertado al Revertir'`).

#### Scenario: Anular cheque con observación previa
- **WHEN** se revierte con `ANULAR_CHEQUE = 1`, `POBSERVACIONES = 'Cheque extraviado'` y el cheque
  tenía `OBSERVACIONES = 'Pago proveedor'`
- **THEN** el cheque reinsertado queda con `OBSERVACIONES = 'Pago proveedor - Cheque extraviado'` y
  `SEMI_MOVIMIENTOS_FONDOS.OBSERVACIONES` del movimiento original es `'Cheque extraviado'`

#### Scenario: Anular cheque sin observación previa
- **WHEN** se revierte con `ANULAR_CHEQUE = 1`, `POBSERVACIONES = 'Cheque extraviado'` y el cheque no
  tenía observación
- **THEN** el cheque reinsertado queda con `OBSERVACIONES = 'Cheque extraviado'`

#### Scenario: Anular cheque sin observación del usuario
- **WHEN** se revierte con `ANULAR_CHEQUE = 1` y sin `POBSERVACIONES`
- **THEN** el cheque reinsertado queda con el texto actual terminado en `' Reinsertado al Revertir'` y
  `SEMI_MOVIMIENTOS_FONDOS.OBSERVACIONES` queda NULL

### Requirement: Los llamadores internos siguen funcionando igual
`PROC_SET_REVERTIR_MOV_FONDO_JK3` SHALL mantener su firma (parámetros de entrada y de salida), de
modo que `PROC_SET_REVERTIR_MOV_FONDO` y `PROC_ANULAR_COMPROBANTE_VENTAS`, que lo invocan con
`POBSERVACIONES = NULL`, obtengan el mismo resultado que antes del cambio.

#### Scenario: Reversión desde PROC_ANULAR_COMPROBANTE_VENTAS
- **WHEN** `PROC_ANULAR_COMPROBANTE_VENTAS` revierte un movimiento a través de
  `PROC_SET_REVERTIR_MOV_FONDO_JK3` con `POBSERVACIONES = NULL`
- **THEN** devuelve `RESULTADO = 1` como antes y el movimiento de reversión queda con
  `OBSERVACIONES` NULL

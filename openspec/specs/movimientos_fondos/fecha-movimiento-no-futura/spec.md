# fecha-movimiento-no-futura Specification

## Purpose

Evita que se graben movimientos de fondos con fecha posterior a la fecha actual en los formularios de
carga de movimientos de fondos, para todos los tipos de comprobante.

## Requirements

### Requirement: Bloqueo de FECHA posterior a la fecha actual al grabar
En `abm/movimientosfondos` (1002011621) y `abm/movimientosfondosV2` (1126613965), al grabar un movimiento
(validación `DatosValidosParaGrabar()` del evento `FORM_SCRIPTS`, disparada por el botón de grabación:
"Aceptar", `CONTROL_FORM_100202276`, en `abm/movimientosfondos`; "Guardar Movimiento" en la V2), si el
control `FECHA` tiene una fecha posterior a la fecha actual, comparando solo el día (sin hora), el
formulario SHALL mostrar `BSAlert("La fecha del movimiento no puede ser posterior a la fecha actual.")` y
SHALL cancelar la grabación sin registrar nada en `MOVIMIENTOS_FONDOS` ni en sus tablas de detalle. El
bloqueo SHALL aplicarse con cualquier tipo de comprobante y cualquier talonario, y no SHALL ofrecer la
opción de confirmar y seguir.

#### Scenario: Egreso con fecha futura
- **WHEN** en `abm/movimientosfondos`, con un talonario con `TALONARIOS.EDITAR_FECHA` activo, el usuario carga un egreso balanceado con `FECHA` = 15/03/2032 y presiona Aceptar (`CONTROL_FORM_100202276`)
- **THEN** se muestra "La fecha del movimiento no puede ser posterior a la fecha actual."
- **AND** no se crea ningún registro en `MOVIMIENTOS_FONDOS`

#### Scenario: Mañana también se bloquea
- **WHEN** el usuario intenta grabar un movimiento con `FECHA` igual a la fecha actual más un día
- **THEN** se muestra el mismo mensaje y no se graba

#### Scenario: Cualquier tipo de comprobante
- **WHEN** el usuario intenta grabar con `FECHA` futura un ingreso o una transferencia de fondos (`ConstantesJKMT.K_TCOMP_TRANSFERENCIAS_FONDOS`)
- **THEN** se muestra el mismo mensaje y no se graba

#### Scenario: Formulario V2
- **WHEN** en `abm/movimientosfondosV2` el usuario intenta grabar un movimiento con `FECHA` futura
- **THEN** se muestra el mismo mensaje y no se graba

#### Scenario: Modal desde Pago a Proveedores
- **WHEN** desde `abm/pagoaproveedores` se abre el modal de Movimiento de Fondos y se intenta grabar con `FECHA` futura
- **THEN** se muestra el mismo mensaje y no se graba

### Requirement: Fechas de hoy y anteriores se graban sin cambios
Con `FECHA` igual a la fecha actual o anterior, los dos formularios SHALL grabar el movimiento igual que
antes del cambio, sin mensajes nuevos y a cualquier hora del día. La validación de `FECHA` vacía SHALL
mantener su mensaje actual ("La fecha del movimiento de fondo es inválida.").

#### Scenario: Fecha de hoy, a última hora
- **WHEN** a las 23:50 el usuario graba un movimiento balanceado con `FECHA` igual a la fecha actual
- **THEN** el movimiento se graba y `MOVIMIENTOS_FONDOS.FECHA` queda con la fecha actual

#### Scenario: Fecha anterior
- **WHEN** el usuario graba un movimiento balanceado con `FECHA` de un día anterior
- **THEN** el movimiento se graba igual que antes del cambio

#### Scenario: Fecha vacía
- **WHEN** el usuario presiona el botón de grabación con `FECHA` vacía
- **THEN** se muestra "La fecha del movimiento de fondo es inválida." y no se graba

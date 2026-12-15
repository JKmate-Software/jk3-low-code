# cambio_clientes_cobro_no_imputado/historial-reasignacion-saldo-favor Specification

## Purpose

Dejar trazabilidad de cada reasignación de un cobro no imputado (saldo a favor) de un cliente a otro:
quién la hizo, cuándo, desde qué cliente, hacia cuál y por qué importes.

## Requirements

### Requirement: Registro de historial al reasignar un cobro no imputado
Al confirmar la reasignación con el botón Asociar (`CONTROL_FORM_11185232`, evento
`CONTROL_FORM_11185232_CLICK`) de `abm/cambioClientesCobroNoImputado`, el sistema SHALL insertar una fila en
`HIST_REASIG_SALDOS_A_FAVOR` con: `FECHA_HORA` (momento de la reasignación), `COD_USUARIO` (usuario
logueado), `COD_MOVIMIENTO_FONDO`, `COD_TALONARIO` y `NRO_COMPROBANTE` del movimiento, `COD_CLIENTE_ORIGEN`
(el cliente que tenía el movimiento antes del cambio), `COD_CLIENTE_DESTINO` (el cliente receptor) y
`MONTO`/`SALDO` (suma de `SALDOS_A_FAVOR.MONTO` y `SALDOS_A_FAVOR.SALDO` del movimiento al momento del
cambio).

#### Scenario: Reasignación exitosa queda registrada
- **WHEN** el usuario carga un cliente emisor con un cobro no imputado (`COD_MOVIMIENTO`), un cliente
  receptor (`COD_CLIENTE_RECEPTOR`) distinto y presiona Asociar
- **THEN** `JKMT_CAMBIO_CLIENTES_PAGO` actualiza `COD_CLIENTE` en `SALDOS_A_FAVOR`, `MOVIMIENTOS_FONDOS` y
  `COMPROBANTES` como hasta ahora
- **AND** existe una fila nueva en `HIST_REASIG_SALDOS_A_FAVOR` con el `COD_CLIENTE_ORIGEN` previo al
  cambio, el `COD_CLIENTE_DESTINO` receptor, el `COD_USUARIO` logueado y la fecha/hora actual

#### Scenario: Movimiento con varias filas de saldo a favor
- **WHEN** el movimiento reasignado tiene más de una fila en `SALDOS_A_FAVOR`
- **THEN** se inserta una sola fila de historial, con `MONTO` y `SALDO` iguales a la suma de esas filas

#### Scenario: Cliente receptor igual al origen
- **WHEN** el cliente receptor es el mismo que ya tenía el movimiento
- **THEN** no se inserta fila de historial (no hubo reasignación) y el comportamiento de los `UPDATE` no
  cambia

### Requirement: Atomicidad entre reasignación e historial
La inserción en `HIST_REASIG_SALDOS_A_FAVOR` MUST ocurrir dentro de la misma ejecución de
`JKMT_CAMBIO_CLIENTES_PAGO` que los `UPDATE`, de modo que ambos se confirmen o se reviertan juntos.

#### Scenario: Falla en cualquier paso
- **WHEN** falla el insert del historial o alguno de los `UPDATE`
- **THEN** el webservice `anularCambioClientes` devuelve error, el formulario muestra el error con
  `BSAlert` y no queda aplicado ningún cambio de cliente ni fila de historial

### Requirement: Comportamiento del formulario sin cambios visibles
`abm/cambioClientesCobroNoImputado` SHALL mantener su layout, validaciones ("Debe cargar un cliente
emisor" / "Debe cargar un cliente receptor") y mensajes actuales; el único cambio es que la llamada a
`anularCambioClientes` envía además `COD_USUARIO` con el usuario logueado.

#### Scenario: Validaciones existentes intactas
- **WHEN** el usuario presiona Asociar sin cliente receptor
- **THEN** se muestra "Debe cargar un cliente receptor" y no se llama a `anularCambioClientes` ni se
  registra historial

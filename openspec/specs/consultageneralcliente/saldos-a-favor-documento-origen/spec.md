# saldos-a-favor-documento-origen Specification

## Purpose

Que la pestaña Saldos a Favor de la Consulta General de Cliente muestre, para cada saldo pendiente
del cliente, el número del documento que lo originó: un comprobante del talonario o un recibo de cobro.

## Requirements

### Requirement: Nro Comprobante muestra el documento de origen del saldo
La columna "Nro Comprobante" de la grilla `GRID_SALDO_FAVOR`, cargada con el webservice
`Get_Saldos_aFavor_Consulta`, SHALL mostrar el número del documento que originó cada saldo
de `SALDOS_A_FAVOR`. Si el saldo tiene comprobante del talonario (`SALDOS_A_FAVOR.NRO_COMPROBANTE`),
SHALL mostrar ese número. Si no lo tiene y el saldo nace de un cobro (`SALDOS_A_FAVOR.COD_MOVIMIENTO_FONDO`),
SHALL mostrar el número del recibo de `MOVIMIENTOS_FONDOS`: `NRO_COMPROBANTE` o, si está vacío,
`NRO_COMPROBANTE_FONDO`. Es el mismo criterio que `NRO_COMPROBANTE_SALDO` de `PROC_GET_SALDOS_A_FAVOR`.
Las columnas Talonario, Fecha y Saldo, el orden (fecha descendente) y el filtro (solo saldos con
importe pendiente) SHALL seguir como hoy.

#### Scenario: Saldo originado por un comprobante del talonario
- **WHEN** el cliente buscado tiene un saldo a favor con `SALDOS_A_FAVOR.NRO_COMPROBANTE` cargado
- **THEN** la fila de `GRID_SALDO_FAVOR` muestra en "Nro Comprobante" ese mismo número, igual que antes del cambio

#### Scenario: Saldo originado por un recibo de cobro
- **WHEN** el cliente buscado tiene un saldo a favor sin `NRO_COMPROBANTE` y con `COD_MOVIMIENTO_FONDO`
  apuntando a un movimiento de `MOVIMIENTOS_FONDOS` con `NRO_COMPROBANTE` cargado (ej. en DESARROLLO,
  cliente 364073, saldo del 19/06/2025 → `X-0001-00027373`; en Honduras, REYES LOPEZ ISABEL XIOMARA,
  saldo de L 1,895.25 del 27/10/2026 → `Z-0017-00037852`)
- **THEN** la fila de `GRID_SALDO_FAVOR` muestra en "Nro Comprobante" el número del recibo, el mismo
  que figura en el recibo impreso y en la pestaña Pagos Clientes para ese cobro

#### Scenario: Recibo con número solo en NRO_COMPROBANTE_FONDO
- **WHEN** el saldo nace de un movimiento de `MOVIMIENTOS_FONDOS` con `NRO_COMPROBANTE` vacío y
  `NRO_COMPROBANTE_FONDO` cargado (ej. en DESARROLLO, cliente 470589, saldo del 23/10/2024 → `0-0001-20241023`)
- **THEN** la fila muestra en "Nro Comprobante" el valor de `NRO_COMPROBANTE_FONDO`

#### Scenario: Saldo sin documento de origen
- **WHEN** el cliente buscado tiene un saldo a favor sin `NRO_COMPROBANTE` y sin `COD_MOVIMIENTO_FONDO`
  (o con un movimiento sin número)
- **THEN** la celda "Nro Comprobante" de esa fila queda vacía, la grilla carga el resto de las filas
  y no aparece ningún error en pantalla

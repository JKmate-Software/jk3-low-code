# inhumaciones-completas Specification

## Purpose

Asegura que la pestaña Inhumaciones de Consulta General de Cliente liste la totalidad de
inhumaciones y exhumaciones reales del cliente, sin perder filas por el camino de vinculación entre
cliente y propuesta que usa hoy el procedure.

## Requirements

### Requirement: La grilla GrillaInhumados1 lista todas las inhumaciones y exhumaciones del cliente
La grilla `GrillaInhumados1` (control `CONTROL_FORM_10020282`, ID grid `100841815`), poblada por el
webservice `InhumadosXCli` sobre `PROC_INHUMADOS_X_CLI`, SHALL incluir todas las inhumaciones y
exhumaciones asociadas al cliente consultado, sin importar el camino por el que la propuesta quede
vinculada a ese cliente.

#### Scenario: Propuesta vinculada al cliente por un camino distinto al de CONTRATOS_CLIENTES directo
- **WHEN** el cliente tiene una propuesta con inhumaciones/exhumaciones registradas en `INHUMACION`,
  pero esa propuesta no tiene fila en `CONTRATOS_CLIENTES` para ese cliente puntual
- **THEN** `GrillaInhumados1` igual incluye esas inhumaciones/exhumaciones en el listado

#### Scenario: Cliente con propuestas ya vinculadas correctamente
- **WHEN** el cliente tiene propuestas ya vinculadas vía `CONTRATOS_CLIENTES -> CONTRATOS ->
  PROPUESTA -> INHUMACION` (el caso que ya funciona hoy)
- **THEN** cada inhumación/exhumación aparece una sola vez en el listado, sin filas duplicadas

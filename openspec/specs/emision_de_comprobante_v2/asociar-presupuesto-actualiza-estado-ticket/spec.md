# emision_de_comprobante_v2/asociar-presupuesto-actualiza-estado-ticket Specification

## Purpose

Garantiza que, al vincular un comprobante de tipo Presupuesto a un ticket desde "Emisión de
Comprobante V2", el ticket avance de bandeja en vez de quedar colgado en su resultado anterior.

## Requirements

### Requirement: Asociar un presupuesto actualiza el resultado del ticket
Al ejecutar `PROC_ASOC_PRESUPUESTO_RECLAMO` con un comprobante de tipo "Presupuesto", el sistema SHALL
resolver la macro `PRESPENTI` de `CONFIGURACION_GENERAL` y registrar un hito nuevo en
`DET_RECLAMOS_CLIENTES` con ese resultado, además de vincular el comprobante en
`RECLAMOS_COMPROBANTES` como hace hoy.

#### Scenario: Asociar un presupuesto válido mueve el ticket a "pendiente de aprobación"
- **WHEN** se llama a `PROC_ASOC_PRESUPUESTO_RECLAMO` con un `P_COD_RECLAMO` existente y un comprobante
  (`P_COD_TALONARIO`, `P_NRO_COMPROBANTE`) de tipo "Presupuesto" no asociado previamente a ese reclamo
- **THEN** el procedure inserta la fila en `RECLAMOS_COMPROBANTES`, resuelve `PRESPENTI` (hoy
  `COD_RESULTADO_RECLAMO`=8, "PRESUPUESTO PENDIENTE APROBACIÓN") e inserta un hito nuevo en
  `DET_RECLAMOS_CLIENTES` con ese resultado, de forma que el último hito del reclamo pasa a ser ese
  resultado

#### Scenario: Macro PRESPENTI no configurada
- **WHEN** se llama a `PROC_ASOC_PRESUPUESTO_RECLAMO` y `CONFIGURACION_GENERAL` no tiene configurada la
  macro `PRESPENTI`
- **THEN** el procedure devuelve `OK`=0 y `ERROR_MSG`='No esta configurada la macro PRESPENTI.', sin
  insertar el hito en `DET_RECLAMOS_CLIENTES` (mismo criterio que `PROC_APR_PRES_TICKET_PORTAL` con
  `PRESAPROTI`)

### Requirement: Solo se asocian comprobantes de tipo Presupuesto
`PROC_ASOC_PRESUPUESTO_RECLAMO` SHALL validar que el comprobante indicado sea de tipo "Presupuesto"
(`TIPOS_COMPROBANTES.TIPO_COMPROBANTE`) antes de vincularlo al ticket y de actualizar su resultado.

#### Scenario: Comprobante de otro tipo
- **WHEN** se llama a `PROC_ASOC_PRESUPUESTO_RECLAMO` con un comprobante existente cuyo
  `TIPOS_COMPROBANTES.TIPO_COMPROBANTE` no es "Presupuesto"
- **THEN** el procedure devuelve `OK`=0 y `ERROR_MSG`='El comprobante relacionado al ticket no es de
  tipo Presupuesto.', sin insertar en `RECLAMOS_COMPROBANTES` ni en `DET_RECLAMOS_CLIENTES`

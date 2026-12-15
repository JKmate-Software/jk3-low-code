# contrato-titular-vigente Specification

## Purpose

Define qué titular muestra el encabezado del contrato de servicios sociales de Plenitud
(`ReportePedidoPlenitud`, datos de `PROC_GET_CONTRATO_VENTASSTMP`) cuando el contrato tuvo un cambio de
titular, para que coincida con la grilla de protegidos (`PROC_GET_CLIENTES_CONTRATO`).

## Requirements

### Requirement: Un único titular, priorizando el vigente
`PROC_GET_CONTRATO_VENTASSTMP(COD_CONFIGURACION)` SHALL devolver como máximo una fila, correspondiente a un
único integrante con parentesco Titular en `CONFIG_CUOTA_PER_CLI_TEMP`: el que tiene `FECHA_SALIDA` nula
(vigente) y, si ninguno la tiene, el de `FECHA_SALIDA` más reciente. Todos los datos de titular del
encabezado (`COD_CLIENTE`, `CLIENTE`, documento, email, teléfonos, edad, fecha de nacimiento,
`DIRECCION_TITULAR`, `BARRIO`) SHALL corresponder a ese integrante.

#### Scenario: Contrato con cambio de titular
- **WHEN** se genera el contrato de la configuración 394434 en `plenitud-or-test`, donde FLOR EUGENIA
  VILLEGAS RAMIREZ figura como Titular con salida 2026-10-27 y JESSICA ANDREA RODAS VILLEGAS como Titular
  vigente
- **THEN** `PROC_GET_CONTRATO_VENTASSTMP` devuelve una sola fila con `COD_CLIENTE = 6429048` (Jessica,
  C.C. 1037607348) y el encabezado del contrato muestra a Jessica, igual que la grilla de protegidos

#### Scenario: Contrato sin titular vigente
- **WHEN** todos los integrantes con parentesco Titular de la configuración tienen `FECHA_SALIDA` cargada
  (contrato dado de baja)
- **THEN** el SP devuelve una fila con el titular de `FECHA_SALIDA` más reciente (el encabezado no queda
  vacío)

#### Scenario: Titular vigente sin barrio
- **WHEN** el titular vigente no tiene barrio en su domicilio ni en `PRE_CONFIG_CLIENTE`
- **THEN** `BARRIO` es nulo y no hereda el barrio de otro titular de la misma configuración

#### Scenario: Contrato con un solo titular
- **WHEN** la configuración tiene un único integrante con parentesco Titular
- **THEN** el SP devuelve la misma fila que antes del cambio

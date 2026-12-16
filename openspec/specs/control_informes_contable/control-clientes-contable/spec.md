# control-clientes-contable Specification

## Purpose

Define cómo el control de clientes de `abm/control_informes_contable` cruza, por documento y para una cuenta contable,
los asientos, el balance por tercero y las cuentas por cobrar, para conciliar la cartera a una fecha de corte.

## Requirements

### Requirement: Una fila por documento
`PROC_GEN_CONTROL_INFORMES` SHALL cargar en `SEMI_CONTROL_INFORMES` una sola fila por cuenta y `NRO_DOC_TERCERO` (sin
espacios al final), aunque los asientos, `PROC_CUENTAS_X_COBRAR_PLENITUD` o `PROC_CUENTAS_X_PAGAR_PLENITUD` traigan ese
documento con varios nombres. `OPERATIVO`, `CUENTAS_POR_COBRAR` y `CUENTAS_POR_PAGAR` SHALL sumar todos los nombres, y
`NOMBRE_TERCERO` SHALL ser uno de ellos. Las cuentas por cobrar y por pagar sin documento (`NULL`) SHALL quedar en una
fila por nombre.

#### Scenario: Documento con tres nombres
- **WHEN** se corre el control con `P_ES_CLIENTE = 1` sobre la cuenta 13050501 y los asientos del documento 800192105
  traen tres nombres, con `OPERATIVO` -4.706.255, 168.989.362 y -82.797.377
- **THEN** `SEMI_CONTROL_INFORMES` tiene una fila para 800192105, con `OPERATIVO` 81.485.730 y, si `SALDOS_3RO` es
  81.485.730, `DIFERENCIA_SALDOS_3RO` 0

#### Scenario: Documento con espacios al final
- **WHEN** los asientos traen el documento `32409235` con y sin espacios al final
- **THEN** `SEMI_CONTROL_INFORMES` tiene una sola fila para ese documento

#### Scenario: Proveedor con dos razones sociales
- **WHEN** se corre el control con `P_ES_CLIENTE = 0` y `PROC_CUENTAS_X_PAGAR_PLENITUD` trae el CUIT 20234309162 con dos
  razones sociales y saldos 5.100.000 y 3.684.729,67
- **THEN** `SEMI_CONTROL_INFORMES` tiene una fila para 20234309162, con `CUENTAS_POR_PAGAR` -8.784.729,67

#### Scenario: Proveedores sin CUIT
- **WHEN** `PROC_CUENTAS_X_PAGAR_PLENITUD` trae cuatro proveedores sin CUIT, con razones sociales distintas
- **THEN** `SEMI_CONTROL_INFORMES` tiene una fila para cada uno

#### Scenario: Controles de proveedores y pasivos
- **WHEN** se corre `PROC_GEN_CONTROL_INFORMES` con `P_ES_CLIENTE` 0 o 2 antes y después del cambio, con los mismos datos
- **THEN** la suma de `OPERATIVO` por documento es la misma, y los documentos con varios nombres quedan en una fila

### Requirement: Diferencia de cuentas por cobrar contra el balance
Con `P_ES_CLIENTE = 1`, `DIFERENCIA_CUENTAS_POR_COBRAR` SHALL ser `CUENTAS_POR_COBRAR - SALDOS_3RO` en todas las filas,
incluidas las que tienen `CUENTAS_POR_COBRAR` 0.

#### Scenario: Saldo a favor en el balance y sin cuentas por cobrar
- **WHEN** un documento tiene `SALDOS_3RO` -8.525.536 y `CUENTAS_POR_COBRAR` 0
- **THEN** `DIFERENCIA_CUENTAS_POR_COBRAR` es 8.525.536

#### Scenario: Cuentas por cobrar mayor que el balance
- **WHEN** un documento tiene `CUENTAS_POR_COBRAR` 86.662.135 y `SALDOS_3RO` 81.485.730
- **THEN** `DIFERENCIA_CUENTAS_POR_COBRAR` es 5.176.405

#### Scenario: Saldos iguales
- **WHEN** un documento tiene el mismo importe en `CUENTAS_POR_COBRAR` y `SALDOS_3RO`
- **THEN** `DIFERENCIA_CUENTAS_POR_COBRAR` es 0

### Requirement: El filtro de diferencias muestra los terceros sin cuentas por cobrar
Después de un control de clientes, `PROC_GET_CONTROL_INFORMES` con `P_VER_DIFERENCIA_CXC_CXP = 1` SHALL devolver también
los terceros con `CUENTAS_POR_COBRAR` 0 y `SALDOS_3RO` distinto de 0.

#### Scenario: Check de diferencias de CxC marcado
- **WHEN** el usuario corre `btnControlClientes` y marca `chkDiferenciaCxCCxP`
- **THEN** `grillaDiferencias` incluye el documento con `SALDOS_3RO` -8.525.536 y `CUENTAS_POR_COBRAR` 0

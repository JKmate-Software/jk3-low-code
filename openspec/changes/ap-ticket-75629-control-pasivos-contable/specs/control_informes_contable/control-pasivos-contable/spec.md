# Spec Delta

## Purpose

Permite a contabilidad controlar, para una cuenta contable de pasivos financieros y a una fecha de corte, que
el saldo contable de cada tercero coincida con el de fondos y con el de los pasivos de Pagos Pasivos
Financieros, y ver qué pasivos y débitos explican la diferencia.

## ADDED Requirements

### Requirement: Control de pasivos por cuenta
El formulario `abm/control_informes_contable` SHALL ofrecer el botón `btnControlPasivos`, que llama a
`PROC_GEN_CONTROL_INFORMES` con `P_ES_CLIENTE = 2` y los mismos filtros que los controles de clientes y
proveedores (`selDatoEjercicio`, `dteFechaDesde`, `dteFechaHasta`, `selCuentaControl`) y llena
`grillaDiferencias` con `PROC_GET_CONTROL_INFORMES`. La fecha de corte del control SHALL ser `dteFechaHasta`.

#### Scenario: Control de pasivos de una cuenta
- **WHEN** el usuario elige en `selCuentaControl` la cuenta 21200502 LEASING INMOBILIARIO, carga
  `dteFechaHasta` 31/10/2026 y presiona `btnControlPasivos`
- **THEN** `grillaDiferencias` lista una fila por tercero (`NRO_DOC_TERCERO`) con `OPERATIVO`, `SALDOS_3RO`,
  `FONDOS_NETO`, `PASIVOS`, `DIFERENCIA_FONDOS` y `DIFERENCIA_PASIVOS`

#### Scenario: Controles de clientes y proveedores sin cambios
- **WHEN** el usuario presiona `btnControlClientes` o `btnControlProveedores`
- **THEN** `PROC_GEN_CONTROL_INFORMES` calcula `OPERATIVO`, `SALDOS_3RO`, `CUENTAS_POR_COBRAR`/
  `CUENTAS_POR_PAGAR` y sus diferencias igual que antes, y `FONDOS_NETO`, `PASIVOS`, `DIFERENCIA_FONDOS` y
  `DIFERENCIA_PASIVOS` quedan en 0

### Requirement: Validaciones del control de pasivos
Con `P_ES_CLIENTE = 2`, `PROC_GEN_CONTROL_INFORMES` SHALL rechazar el control con `RESULTADO = 0` y un
`MENSAJE_ERROR` que el formulario muestra con `BSAlert`, sin generar filas, cuando falte `P_COD_CUENTA`,
cuando falte `P_FECHA_HASTA`, o cuando ninguna cuenta de fondos con `GENERA_PAGO_PASIVO = 1` tenga
`COD_CUENTA_CONTABLE` igual a `P_COD_CUENTA`.

#### Scenario: Sin cuenta
- **WHEN** el usuario presiona `btnControlPasivos` con `selCuentaControl` vacío
- **THEN** se muestra el mensaje de que falta la cuenta contable y `grillaDiferencias` no se llena

#### Scenario: Sin fecha de corte
- **WHEN** el usuario presiona `btnControlPasivos` con `dteFechaHasta` vacío
- **THEN** se muestra el mensaje de que falta la fecha hasta (fecha de corte) y `grillaDiferencias` no se
  llena

#### Scenario: Cuenta que no es de pasivos
- **WHEN** el usuario elige una cuenta contable sin cuenta de fondos asociada con `GENERA_PAGO_PASIVO = 1`
  y presiona `btnControlPasivos`
- **THEN** se muestra el mensaje de que la cuenta no tiene cuentas de fondos de pasivos asociadas

### Requirement: Saldo de fondos por tercero
`FONDOS_NETO` SHALL ser, por tercero, la suma de `DEBE - HABER` de `DET_MOVIMIENTOS_FONDOS` de las cuentas de
fondos con `GENERA_PAGO_PASIVO = 1` y `COD_CUENTA_CONTABLE = P_COD_CUENTA`, de movimientos con fecha menor o
igual al corte (día completo), incluidos los revertidos y sus reversiones, que se compensan entre sí.

#### Scenario: Saldo de fondos deudor
- **WHEN** se corre el control de pasivos de la cuenta 21200502 con corte 31/10/2026 en Plenitud
- **THEN** el tercero BANCOLOMBIA S.A. muestra `FONDOS_NETO` 167.842.057 (saldo deudor de la cuenta de
  fondos 13710 LEASING INMOBILIARIO)

### Requirement: Saldo de pasivos con signo por tercero
`PASIVOS` SHALL ser, por tercero, `0 -` la suma del saldo al corte de sus pasivos, con el universo y el
cálculo de la consulta de saldos a fecha de corte (alta no revertida, sin "Reversión de fondos", neteo de
débitos del mismo movimiento, pagos no revertidos hasta el corte), sin límite de fecha desde y **sin
excluir** los pasivos con saldo 0 o negativo.

#### Scenario: Pasivo sobrepagado
- **WHEN** se corre el control de pasivos de la cuenta 21200502 con corte 31/10/2026 en Plenitud
- **THEN** el tercero BANCOLOMBIA S.A. muestra `PASIVOS` 164.487.820, porque el pasivo
  S-0101-00000006 (movimiento 1090526) tiene monto neto 0 y pagos aplicados por 164.487.820

#### Scenario: Pasivo revertido
- **WHEN** un pasivo tiene `COD_MOVIMIENTO_REVERTIDO` no nulo en su movimiento de alta
- **THEN** no suma en `PASIVOS`, aunque tenga pagos aplicados en `PAGOS_PASIVOS`

### Requirement: Diferencias del control de pasivos
`DIFERENCIA_FONDOS` SHALL ser `FONDOS_NETO - SALDOS_3RO` y `DIFERENCIA_PASIVOS` SHALL ser
`PASIVOS - FONDOS_NETO`. Los importes del control usan el signo de `OPERATIVO` (debe menos haber: un pasivo
pendiente es negativo).

#### Scenario: Diferencia por un pago aplicado a un pasivo revertido
- **WHEN** se corre el control de pasivos de la cuenta 21200502 con corte 31/10/2026 en Plenitud
- **THEN** el tercero BANCOLOMBIA S.A. muestra `DIFERENCIA_PASIVOS` -3.354.237, el importe del pago
  E-1023-00001887 (movimiento 1398582) aplicado al pasivo revertido del movimiento 1179095

### Requirement: Ver solo terceros con diferencias de pasivos
El formulario SHALL ofrecer el check `chkDiferenciaPasivos`. Al marcarlo, `PROC_GET_CONTROL_INFORMES` con
`P_VER_DIFERENCIA_PASIVOS = 1` SHALL devolver solo los terceros con `DIFERENCIA_FONDOS` o
`DIFERENCIA_PASIVOS` distinta de 0, combinado con los checks existentes como hoy (alcanza con cumplir uno).

#### Scenario: Filtrar por diferencias de pasivos
- **WHEN** después de un control de pasivos el usuario marca `chkDiferenciaPasivos`
- **THEN** `grillaDiferencias` se recarga solo con los terceros con alguna de esas dos diferencias

#### Scenario: Sin ningún check
- **WHEN** ningún check de diferencias está marcado
- **THEN** `grillaDiferencias` muestra todos los terceros del control

### Requirement: Detalle de pasivos de un tercero
En un control de pasivos, `btnVerDetalles` sobre un tercero de `grillaDiferencias` SHALL llenar la grilla
`grillaPasivos` con los pasivos del tercero en las cuentas del control (comprobante, fecha, leyenda, monto
neto, pagado al corte y saldo al corte con signo), incluidos los de saldo 0 o negativo. `grillaOperativo`
SHALL llenarse como hoy; `grillaCxCCxP` y `grillaCtaCte` (de proveedores) SHALL quedar vacías.

#### Scenario: Detalle con un pasivo sobrepagado
- **WHEN** después del control de pasivos de la 21200502 con corte 31/10/2026 el usuario selecciona
  BANCOLOMBIA S.A. y presiona `btnVerDetalles`
- **THEN** `grillaPasivos` muestra el pasivo S-0101-00000006 con monto 0, pagado 164.487.820 y saldo
  -164.487.820, y el pasivo S-0101-00000022 con saldo 0

### Requirement: Débitos sin aplicar de un tercero
La misma grilla `grillaPasivos` SHALL listar, con tipo "Débito sin aplicar", cada movimiento hasta el corte
(no revertido, no "Reversión de fondos") cuyo débito en la cuenta para el tercero supera lo aplicado a
pasivos vigentes más lo neteado en ese movimiento, por el importe no aplicado.

#### Scenario: Pago aplicado a un pasivo revertido
- **WHEN** se ve el detalle de BANCOLOMBIA S.A. del control de la 21200502 con corte 31/10/2026
- **THEN** `grillaPasivos` lista el pago E-1023-00001887 como débito sin aplicar por 3.354.237

#### Scenario: Débito de una reclasificación en otro movimiento
- **WHEN** se ve el detalle de COMPAÑIA DE FINANCIAMIENTO LEASING BANCOLOMBIA S.A del control de la cuenta
  21200501 LEASING MOBILIARIO con corte 31/10/2026
- **THEN** `grillaPasivos` lista el pasivo S-0101-00000022 con saldo -173.167,64 y el movimiento
  C-0101-00001811 como débito sin aplicar por 173.167,64

#### Scenario: Diferencia explicada
- **WHEN** un tercero tiene `DIFERENCIA_PASIVOS` distinta de 0 y los pagos de la cuenta están aplicados a
  pasivos del mismo tercero que los paga
- **THEN** la suma de los débitos sin aplicar de su detalle es igual a `0 - DIFERENCIA_PASIVOS`

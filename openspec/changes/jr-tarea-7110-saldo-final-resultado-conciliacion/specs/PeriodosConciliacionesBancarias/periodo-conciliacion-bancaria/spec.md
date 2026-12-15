## MODIFIED Requirements

### Requirement: Pantalla agrupada en secciones
El formulario SHALL presentar los datos de `CONCILIACIONES_BANCARIAS` en cinco secciones con
título, en este orden: Cuenta (`ddlCuentasDeFondos`, `lblNombreBanco`), Extracto del banco
(`FECHA_EXTRACTO_DESDE`, `FECHA_EXTRACTO_HASTA`, `SALDO_INICIAL`, `SALDO_FINAL`), Movimientos del
sistema a conciliar (`FECHA_PENDIENTE_DESDE`, `FECHA_PENDIENTE_HASTA`), Opción avanzada
(`ACUMULA_SALDO_CARTOLA`) y Resultado de la conciliación (solo lectura, ver capability
`PeriodosConciliacionesBancarias/resultado-conciliacion`).

#### Scenario: Abrir un período
- **WHEN** el usuario abre un período en `abm/PeriodosConciliacionesBancarias`
- **THEN** ve las cinco secciones con sus títulos y, dentro de "Extracto del banco", las fechas
  desde/hasta, el saldo inicial y el saldo final juntos

## ADDED Requirements

### Requirement: Saldo final editable y opcional
El formulario SHALL mostrar `SALDO_FINAL` en el input `saldoFinal`, rotulado como saldo final según
el extracto, editable y no obligatorio (`REQUERIDO = 0`). SHALL grabar lo que el usuario cargue,
SHALL aceptar valores negativos y SHALL permitir guardar el período con el saldo final vacío.

#### Scenario: Ver el saldo final de un período cerrado
- **WHEN** el usuario abre el período 2329 (cuenta 77, extracto 01/11/2026 - 30/11/2026)
- **THEN** `saldoFinal` muestra 6.162,45, el `SALDO_FINAL` guardado

#### Scenario: Corregir el saldo final
- **WHEN** el usuario cambia `saldoFinal` de un período abierto a 7000,50 y guarda
- **THEN** el período queda con `SALDO_FINAL = 7000.5`

#### Scenario: Saldo final vacío
- **WHEN** el usuario da de alta un período sin cargar `saldoFinal`
- **THEN** el período se guarda con `SALDO_FINAL` nulo y no se marca ningún campo obligatorio

#### Scenario: Saldo final negativo
- **WHEN** el usuario carga -250,00 en `saldoFinal` y guarda
- **THEN** el período se guarda con `SALDO_FINAL = -250`

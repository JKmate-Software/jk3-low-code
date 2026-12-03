## Purpose

Muestra, al abrir un período de conciliación bancaria, cómo quedó la conciliación: lo conciliado, las
partidas pendientes, el total conciliado y los pendientes de conciliar, con los mismos importes que
la Ficha de Conciliaciones Bancarias de desktop.

## ADDED Requirements

### Requirement: Totales del período calculados en la base
`PROC_GET_TOTALES_CONCILIACION(P_COD_CONCILIACION)` SHALL devolver una fila con Debe, Haber y Total
(Debe - Haber) de: Conciliado (`DET_CONCILIACIONES_BANCARIAS` del período), Pendientes
(`DET_CONCILIACIONES_PENDIENTES` del período) y Pendientes Conciliación (`DEBE_PENDIENTE_CONCILIAR`
/ `HABER_PENDIENTE_CONCILIAR`), más `TOTAL_CONCILIACION`, con `RESULTADO`/`MENSAJE_ERROR`. Sin
importes, devuelve 0, nunca nulo.

#### Scenario: Período con movimientos conciliados
- **WHEN** se llama `PROC_GET_TOTALES_CONCILIACION(2329)`
- **THEN** devuelve `RESULTADO = 1`, Conciliado Debe 1206,12, Haber 0, Total 1206,12, Pendientes en
  0 y Pendientes Conciliación en 0

#### Scenario: Período con partidas pendientes
- **WHEN** se llama `PROC_GET_TOTALES_CONCILIACION(967)`
- **THEN** Pendientes devuelve Debe 23210,32, Haber 169,32 y Total 23041,00

#### Scenario: Período inexistente
- **WHEN** se llama `PROC_GET_TOTALES_CONCILIACION` con un código que no existe o nulo
- **THEN** devuelve `RESULTADO = 0` y un `MENSAJE_ERROR` que lo indica

### Requirement: Total Conciliación desde el saldo inicial
`TOTAL_CONCILIACION` SHALL ser `SALDO_INICIAL` + Debe conciliado - Haber conciliado, sin sumar las
partidas pendientes, igual que desktop. Un `SALDO_INICIAL` nulo cuenta como 0.

#### Scenario: Total del período 2329
- **WHEN** se llama `PROC_GET_TOTALES_CONCILIACION(2329)` (saldo inicial 4836,33)
- **THEN** `TOTAL_CONCILIACION` es 6042,45

#### Scenario: Total del período 967
- **WHEN** se llama `PROC_GET_TOTALES_CONCILIACION(967)` (saldo inicial 226384,32, conciliado neto
  -86751,78)
- **THEN** `TOTAL_CONCILIACION` es 139632,54, sin sumar sus pendientes

### Requirement: Sección de resultado en el formulario
Al abrir un período, `abm/PeriodosConciliacionesBancarias` SHALL mostrar en la sección "Resultado de
la conciliación", solo lectura y con formato de moneda, los importes de
`PROC_GET_TOTALES_CONCILIACION`: filas Conciliado, Pendientes y Pendientes Conciliación con Debe /
Haber / Total, y Total Conciliación.

#### Scenario: Abrir el período 2329
- **WHEN** el usuario abre el período 2329
- **THEN** ve Conciliado 1.206,12 / 0,00 / 1.206,12, Pendientes en cero, Total Conciliación
  6.042,45 y Pendientes Conciliación en cero, igual que desktop

#### Scenario: Los totales no se editan
- **WHEN** el usuario intenta escribir en un importe de la sección de resultado
- **THEN** no puede: son de solo lectura y no se graban con el período

### Requirement: Resultado en un alta
En un alta (`FORM_ONAFTERNEWRECORD`), el formulario SHALL mostrar la sección de resultado con todos
los importes en cero, sin llamar a `PROC_GET_TOTALES_CONCILIACION`.

#### Scenario: Nuevo período
- **WHEN** el usuario da de alta un período
- **THEN** la sección de resultado muestra todos los importes en 0,00 y no aparece ningún error

### Requirement: Errores de los totales visibles
Si `PROC_GET_TOTALES_CONCILIACION` falla o devuelve `RESULTADO = 0`, el formulario SHALL avisarlo con
`BSAlert` (con `MENSAJE_ERROR` o el detalle del error) y dejar los importes vacíos, sin impedir ver ni
editar el período.

#### Scenario: Falla el webservice
- **WHEN** el webservice `PROC_GET_TOTALES_CONCILIACION` falla al abrir un período
- **THEN** se muestra un `BSAlert` con el error, los importes quedan vacíos y el resto del período se
  ve normalmente

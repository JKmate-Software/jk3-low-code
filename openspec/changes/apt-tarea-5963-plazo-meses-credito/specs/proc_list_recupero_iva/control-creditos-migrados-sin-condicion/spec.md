# Spec Delta

## Purpose

Permite que el personal de IT del cliente identifique los créditos migrados que no tienen condición de
venta real ni en el crédito ni en la factura (ambos con 1 "MIGRACION"), para que les configure la
condición correcta y el reporte de recupero de IVA muestre su `PLAZO_MESES`.

## ADDED Requirements

### Requirement: Listado de créditos migrados sin condición de venta
La consulta de control `docs/auditorias/creditos-migrados-sin-condicion-venta.md` SHALL devolver una fila
por cada crédito (`CREDITOS`) con `COD_CONDICION_VENTA = 1` cuya factura origen
(`CREDITOS.COD_TALONARIO_FACTURA` + `NUMERO_FACTURA`) también tenga `COMPROBANTES.COD_CONDICION_VENTA = 1`.
Es un único `SELECT`, de solo lectura, sin `WHERE EXISTS` correlacionados.

#### Scenario: Crédito con factura y crédito en MIGRACION
- **WHEN** el crédito 139881 (contrato 124983) y su factura `A-0001-00139881` tienen la condición 1
- **THEN** la consulta devuelve una fila para el crédito 139881

#### Scenario: Crédito con condición real no se lista
- **WHEN** el crédito 142301 tiene la condición 69 aunque su factura tenga la condición 1
- **THEN** la consulta no devuelve una fila para el crédito 142301

### Requirement: Datos de referencia para configurar
Cada fila SHALL incluir `COD_CREDITO`, `LEGAJO` (número de contrato), `FECHA_CONTRATO`, `SUCURSAL`,
`COD_CLIENTE`, `CLIENTE`, `COD_TALONARIO_FACTURA`, `NUMERO_FACTURA`, `TOTAL_FACTURA`, `CANT_CUOTAS`
(números de cuota distintos), `PRIMER_VENCIMIENTO` y `ULTIMO_VENCIMIENTO`, contando solo cuotas no
anuladas, ordenadas por `SUCURSAL` y `LEGAJO`. La consulta MUST NOT calcular ni sugerir un plazo.

#### Scenario: Referencia de cuotas del crédito 139401
- **WHEN** el crédito 139401 (contrato 124686) tiene 172 números de cuota no anulados con vencimientos entre 31/07/2025 y 17/03/2029
- **THEN** su fila devuelve `CANT_CUOTAS = 172`, `PRIMER_VENCIMIENTO = 2025-07-31` y `ULTIMO_VENCIMIENTO = 2029-03-17`

#### Scenario: Total de la consulta
- **WHEN** se corre la consulta en tepic-prod antes de que IT configure ningún crédito
- **THEN** devuelve 1.581 filas, una por crédito

#### Scenario: Crédito ya configurado sale de la lista
- **WHEN** IT cambia la condición de venta de un crédito listado a una condición distinta de 1
- **THEN** ese crédito deja de aparecer en la consulta y el reporte de recupero de IVA le muestra el `PLAZO_MESES` de esa condición

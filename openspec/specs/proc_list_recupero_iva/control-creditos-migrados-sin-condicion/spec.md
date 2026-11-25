# proc_list_recupero_iva/control-creditos-migrados-sin-condicion Specification

## Purpose

Permite que el personal de IT del cliente identifique los créditos migrados que no tienen condición de
venta real ni en el crédito ni en la factura (ambos con 1 "MIGRACION"), para que les configure la
condición correcta y el reporte de recupero de IVA muestre su `PLAZO_MESES`.

## Requirements

### Requirement: Listado de créditos migrados sin condición de venta
La consulta de control `docs/auditorias/creditos-migrados-sin-condicion-venta.md` SHALL devolver una fila
por cada crédito (`CREDITOS`) con `COD_CONDICION_VENTA = 1` cuya factura origen
(`CREDITOS.COD_TALONARIO_FACTURA` + `NUMERO_FACTURA`) también tenga `COMPROBANTES.COD_CONDICION_VENTA = 1`.
Es un único `SELECT`, de solo lectura, sin `WHERE EXISTS` correlacionados.

#### Scenario: Crédito con factura y crédito en MIGRACION
- **WHEN** el crédito 143657 (contrato 130757) y su factura `C-0001-00142450` tienen la condición 1
- **THEN** la consulta devuelve una fila para el crédito 143657

#### Scenario: Crédito con condición real no se lista
- **WHEN** el crédito 142301 tiene la condición 69 aunque su factura tenga la condición 1
- **THEN** la consulta no devuelve una fila para el crédito 142301

### Requirement: Datos de referencia para configurar
Cada fila SHALL incluir `COD_CREDITO`, `LEGAJO` (número de contrato), `FECHA_CONTRATO`, `SUCURSAL`,
`COD_CLIENTE`, `CLIENTE`, `COD_TALONARIO_FACTURA`, `NUMERO_FACTURA`, `TOTAL_FACTURA`, `CANT_CUOTAS`
(números de cuota distintos), `PRIMER_VENCIMIENTO` y `ULTIMO_VENCIMIENTO`, contando solo cuotas no
anuladas, ordenadas por `SUCURSAL` y `LEGAJO`. La consulta MUST NOT calcular ni sugerir un plazo.

#### Scenario: Referencia de cuotas del crédito 139401
- **WHEN** antes de la corrección desde la migración, el crédito 139401 (contrato 124686) tiene la condición 1 y 172 números de cuota no anulados con vencimientos entre 31/07/2025 y 17/03/2029
- **THEN** su fila devuelve `CANT_CUOTAS = 172`, `PRIMER_VENCIMIENTO = 2025-07-31` y `ULTIMO_VENCIMIENTO = 2029-03-17`

#### Scenario: Total de la consulta
- **WHEN** se corre la consulta en tepic-prod antes de la corrección desde la migración y antes de que IT configure ningún crédito
- **THEN** devuelve 1.581 filas, una por crédito

#### Scenario: Total después de la corrección desde la migración
- **WHEN** se corre la consulta en tepic-prod después de aplicar la corrección desde `MIG_VICSFCONTRATOD` y antes de que IT configure ningún crédito
- **THEN** devuelve 1.154 filas, una por crédito, todos sin renglones en la migración

### Requirement: Corrección desde la migración de Intelisis
A cada crédito de este listado cuya factura aparece en `MIG_VICSFCONTRATOD` (`COD_TALONARIO` +
`NRO_COMPROBANTE`) con una única `VICSFCONDICIONSALDO`, la corrección
`db-scripts/PROC_LIST_RECUPERO_IVA/pendientes/04-creditos-migrados-condicion-desde-intelisis.sql` SHALL
asignarle en `CREDITOS.COD_CONDICION_VENTA` la condición de `CONDICIONES_VENTAS` con esa descripción
(sin distinguir mayúsculas ni espacios en los extremos), con estas equivalencias fijas: "Contado" → 68
"CONTADO CTTO" y "1 Mes" → 166. La corrección MUST NOT modificar `COMPROBANTES` ni créditos con condición
distinta de 1.

#### Scenario: Crédito migrado a 52 meses
- **WHEN** el crédito 139881 (contrato 124983) tiene la condición 1 y en la migración su factura `A-0001-00139881` tiene "52 Meses"
- **THEN** queda con `COD_CONDICION_VENTA = 189`, sale de la consulta de control, y sus filas `CREDITOS` del reporte devuelven `PLAZO_MESES = 52`

#### Scenario: Crédito migrado de contado
- **WHEN** el crédito 141802 (contrato 129174) tiene la condición 1 y en la migración figura "Contado"
- **THEN** queda con `COD_CONDICION_VENTA = 68` y sus cobros salen en la sección `CTA CTE CONTADO` del reporte, no en `CREDITOS`

#### Scenario: Condición duplicada "1 Mes"
- **WHEN** el crédito 100364 (contrato 76441) tiene la condición 1 y en la migración figura "1 Mes"
- **THEN** queda con `COD_CONDICION_VENTA = 166`

#### Scenario: Condición deshabilitada
- **WHEN** el crédito 141506 (contrato 128980) tiene la condición 1 y en la migración figura "49 MESES 97 CATORCENAS"
- **THEN** queda con `COD_CONDICION_VENTA = 293`, aunque esa condición esté deshabilitada

#### Scenario: Crédito que no está en la migración
- **WHEN** la factura del crédito 143657 (contrato 130757) no tiene renglones en `MIG_VICSFCONTRATOD`
- **THEN** el crédito sigue con la condición 1 y en la consulta de control

#### Scenario: Factura sin cambios
- **WHEN** se aplica la corrección
- **THEN** `COMPROBANTES.COD_CONDICION_VENTA` de las facturas de los 427 créditos corregidos sigue en 1

#### Scenario: Crédito ya configurado sale de la lista
- **WHEN** IT cambia la condición de venta de un crédito listado a una condición distinta de 1
- **THEN** ese crédito deja de aparecer en la consulta y el reporte de recupero de IVA le muestra el `PLAZO_MESES` de esa condición

## ADDED Requirements

### Requirement: Facturas de construcción 2026 de la planilla del cliente
En tepic-prod, los 118 comprobantes de proveedores de `workspace/Correcion Construccion.xlsx` (identificados
por número de comprobante y proveedor) SHALL quedar con `COD_TIPO_COMPROBANTE` = 10941 ("Factura
Construccion"). Cada renglón SHALL tener el IVA discriminado según la tasa del concepto en la planilla, con
su fila en `DET_COMPROBANTES_PROV_ALICUOTAS` (`ES_IVA` = 1):

- 16% (alícuota 77, tipo 1): `NETO = ROUND(T / 1.16, 2)`, `IVA = T - NETO`.
- 0% (alícuota 102, tipo 55): `NETO = T`, `IVA = 0`.

`T` es el total del renglón. `EXENTO` y `NO_GRAVADO` quedan en 0. La cabecera SHALL tener NETO e IVA iguales
a la suma del detalle, y `TOTAL` y el asiento no cambian.

#### Scenario: Anticipo de construcción al 16%
- **WHEN** se consulta en tepic-prod 0-0000-00002401 del proveedor 10352 (MEDIA LUNA), `CPRO-0004`, total 242028.13
- **THEN** tiene tipo 10941, NETO 208644.94, IVA 33383.19, EXENTO 0 y una fila de alícuota 77 con `IMPORTE` 33383.19

#### Scenario: Pasto al 0%
- **WHEN** se consulta 0-0000-00000111 del proveedor 11422 (MARISCAL MOYA), `CPRO-0002`, total 97500
- **THEN** tiene tipo 10941, NETO 97500, IVA 0, EXENTO 0 y una fila de alícuota 102 con `IMPORTE` 0

#### Scenario: Tierra negra al 16%
- **WHEN** se consulta 0-0000-00041428 del proveedor 10712 (CLASIFICADORA), `CPRO-0003`, total 46800
- **THEN** tiene tipo 10941, NETO 40344.83 e IVA 6455.17 (la planilla trae 40344.84 / 6455.16: se aplica el redondeo del SP)

#### Scenario: Mismo número de otro proveedor
- **WHEN** existe un comprobante con el mismo número que uno de la planilla pero de otro proveedor (por ejemplo, 0-0000-00000130 del 12249 o 0-0000-00002444 del 10324)
- **THEN** conserva su tipo y su detalle

#### Scenario: Comprobantes ya corregidos
- **WHEN** se corre la corrección sobre los 8 comprobantes que ya tenían tipo 10941 e IVA (0-0000-00002488, 2489, 2491, 2492, 2493, 2495, 2496 y 0-0000-6377DEE2)
- **THEN** su detalle y su cabecera no cambian

#### Scenario: Totales de la corrección
- **WHEN** se ejecuta `TMP_CORREGIR_IVA_CONSTRUCCION('2026-01-01')` después del cambio de configuración y de tipo
- **THEN** devuelve `RESULTADO` 1, `RENGLONES` 110, `COMPROBANTES` 110, `IMPORTE_IVA` 3177592.27 y `RENGLONES_EXCLUIDOS` 0

### Requirement: Configuración de IVA de los conceptos de construcción
En tepic-prod, los artículos de construcción SHALL tener la configuración de IVA de la planilla: `CPRO-0002`
al 0% (alícuota 102, tipo 55), y `CPRO-0001`, `CPRO-0003`, `CPRO-0004`, `CPRO-0009` y `CPRO-0012` al 16%
(alícuota 77, tipo 1). Cada uno queda 'Gravado' y con una única fila en `ARTICULOS_TIPOS_ALICUOTAS`.

#### Scenario: Conceptos corregidos
- **WHEN** se consultan `ARTICULOS` y `ARTICULOS_TIPOS_ALICUOTAS` de `CPRO-0002`, `CPRO-0003` y `CPRO-0004`
- **THEN** los tres están en 'Gravado'; `CPRO-0002` tiene una sola fila (55, 102, 102, 1), y `CPRO-0003` y `CPRO-0004` una sola fila (1, 77, 77, 1)

## ADDED Requirements

### Requirement: IVA sumado al neto del renglón en tipos con IVA no computable
Cuando el tipo del comprobante (`COMPROBANTES_PROVEEDORES.COD_TIPO_COMPROBANTE`) tiene
`TIPOS_COMPROBANTES.IVA_NO_COMPUTABLE = 1`, `GENERAR_ASIENTO_PROV` SHALL asentar, en las macros
`CP_DARTNET` y `CP_DCONNET`, el importe de cada renglón del detalle como
`NETO + NO_GRAVADO + EXENTO` más la suma de `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE` con `ES_IVA = 1` y
`ORDEN_DETALLE` igual al `ORDEN` del renglón, en la misma cuenta que resuelve hoy la macro.

#### Scenario: Factura no deducible con IVA 16%
- **WHEN** se genera el asiento de 0-0000-00009999 (`COD_COMPROBANTE_PROVEEDOR` 23054, tipo 10939) con el tipo marcado y el modelo 88 configurado con `CP_DARTNET` + `CP_DETIMPU` (Debe) y `CP_TOTAL` (Haber)
- **THEN** el renglón de `COME-0004` va al Debe de la cuenta 5123 por 232 (200 + 32 de IVA) y el de `ND-0001` al Debe de la 5053 por 116 (100 + 16)

#### Scenario: Renglón sin IVA
- **WHEN** en ese mismo asiento se asienta `ND-0002` (IVA 0%, importe de IVA 0)
- **THEN** su renglón va por 500, igual que sin la marca

### Requirement: IVA no duplicado y retenciones aparte
Con `IVA_NO_COMPUTABLE = 1`, las macros `CP_DARTIMP`, `CP_DCONIMP` y `CP_DETIMPU` MUST NOT asentar las
filas de `DET_COMPROBANTES_PROV_ALICUOTAS` con `ES_IVA = 1` que pertenecen a un renglón del detalle, y
SHALL seguir asentando las filas con `ES_IVA = 0` (retenciones y percepciones) en renglones propios, con la
cuenta que resuelven hoy. El asiento SHALL quedar balanceado.

#### Scenario: Retención en renglón aparte
- **WHEN** se genera el asiento de 0-0000-00009999 con la configuración del escenario anterior
- **THEN** la retención "ISR RESICO GENERAL 1.25%" (-2,5) va al Haber de la cuenta 3990 por 2,5, el proveedor al Haber por 1.013,5, no hay renglones de IVA en la 4260, y Debe = Haber = 1.016

### Requirement: Sin cambios en tipos sin la marca
Para tipos con `IVA_NO_COMPUTABLE` en 0 o nulo, `GENERAR_ASIENTO_PROV` SHALL generar los mismos renglones
(cuenta, Debe, Haber, leyenda) que antes del change.

#### Scenario: Factura deducible
- **WHEN** se regenera en DESARROLLO el asiento de un comprobante de "Factura Comprobacion" (tipo 10704, modelo 71) antes y después del change
- **THEN** los renglones de `DET_ASIENTOS_MODULOS` coinciden

### Requirement: Tercero en el detalle del asiento
Al terminar, `GENERAR_ASIENTO_PROV` SHALL ejecutar `PROC_ACT_TERCERO(:COD_ASIENTO_MODULO)`, que completa
`DET_ASIENTOS_MODULOS.TERCERO` y `NRO_DOCUMENTO` con la razón social y el CUIT del proveedor.

#### Scenario: Asiento de compras
- **WHEN** se genera el asiento de un comprobante de proveedor
- **THEN** sus renglones en `DET_ASIENTOS_MODULOS` tienen `TERCERO = PROVEEDORES.RAZON_SOCIAL` y `NRO_DOCUMENTO = PROVEEDORES.CUIT`

### Requirement: Resolución condicional compatible con la llamada sin renglón
`PROC_GET_CUENTA_X_COND_REG_PROV` SHALL recibir `ORDEN` como último parámetro, con `DEFAULT NULL`. Con
`ORDEN` informado SHALL filtrar las condiciones de detalle por ese renglón (comportamiento actual de
DESARROLLO); con `ORDEN` nulo u omitido SHALL considerar todos los renglones del artículo (comportamiento
de la versión de 5 parámetros).

#### Scenario: Llamada de 5 parámetros
- **WHEN** se invoca `PROC_GET_CUENTA_X_COND_REG_PROV(<comprobante>, <articulo>, NULL, <aplicador>, 0)` sin `ORDEN`
- **THEN** compila y devuelve la cuenta resuelta igual que la versión anterior

#### Scenario: Llamada con renglón
- **WHEN** `GENERAR_ASIENTO_PROV` regenera el asiento de un comprobante de tipo 10704 con reglas condicionales de IVA por artículo
- **THEN** las cuentas de IVA coinciden con las del asiento generado antes del change

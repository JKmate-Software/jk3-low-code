## Purpose

Define qué muestra el reporte `cuentaCorrienteProveedorPorImputacion` (cuenta corriente de proveedores
por imputación) que abre `abm/listado_compras_cta_cte_proveedores_imputacion`: cada factura con los
pagos que la cancelan, la fecha y la retención de cada comprobante, y los totales por proveedor.

## ADDED Requirements

### Requirement: Fecha propia de cada comprobante
La columna Fecha del reporte `cuentaCorrienteProveedorPorImputacion` (componente `Text23`) SHALL mostrar
`PROC_GET_CTA_CTE_PROV_IMPU_FMT.FECHA_COMP_IMPUTADO`, la fecha del comprobante de esa fila: la de la
factura en la fila de factura y la del pago en la fila de pago. El orden de las filas SHALL seguir
siendo el de `PROC_GET_CTA_CTE_PROV_IMPU_FMT` (por `FECHA`, que agrupa cada pago bajo la factura que
cancela).

#### Scenario: Pago posterior a la factura (caso del ticket)
- **WHEN** se emite el reporte para SUC. DE DOMINGO WEHBE (`COD_PROVEEDOR` 9351) del 01/11/2026 al
  30/11/2026 en Flores
- **THEN** la OP P-0001-00002484 aparece debajo de la factura A-0003-00002915 con Fecha 18/11/2026 y la
  factura con 12/11/2026
- **AND** la OP P-0001-00002485 aparece debajo de la factura A-0003-00002909 con Fecha 18/11/2026 y la
  factura con 06/11/2026

#### Scenario: Factura y comprobantes no imputados
- **WHEN** una fila es una factura (`PRIORIDAD` 1) o un comprobante "No Imputados"
- **THEN** la Fecha es la del propio comprobante, igual que antes del cambio

#### Scenario: Nota de débito imputada
- **WHEN** una fila es una nota de débito imputada a una factura (`PRIORIDAD` 3) o un pago de esa nota
  (`PRIORIDAD` 4)
- **THEN** la Fecha es la de la nota de débito o la del pago, respectivamente, y no la de la factura

### Requirement: Retención de cada fila
La columna Retención del reporte (componente `Text31`) SHALL mostrar
`PROC_GET_CTA_CTE_PROV_IMPU_FMT.RETENCIONES` (importe con formato). `CTA_CTE_PROVEEDOR_IMPUTACION`
SHALL devolver en `RETENCION`:
- en la fila de factura o nota de débito, la suma de `PROC_GET_PROV_RETEN_X_COMP` del comprobante;
- en la fila de pago de una factura de contado, las retenciones (`PROC_GET_RETENCIONES_MOVI`) del
  movimiento de fondos de la factura;
- en la fila de pago de una factura a cuenta corriente y en los pagos posteriores al período
  (`DET_IMPUTACION_FECHA_POST`), las retenciones del movimiento de fondos que pagó la cuota
  (`COD_MOVIMIENTO_FONDO_CUOTA`);
- 0 cuando no hay retenciones.

#### Scenario: OP con retención que paga una factura a cuenta corriente
- **WHEN** una OP con retenciones en `PROVEEDORES_RETENCIONES` cancela una cuota de una factura a
  cuenta corriente dentro del período
- **THEN** la fila de esa OP muestra en Retención la suma de ganancias, ingresos brutos e IVA retenidos
  en esa OP (hoy sale 0)

#### Scenario: Pago posterior al período sin retención
- **WHEN** el primer bloque del proveedor (pagos del período de facturas anteriores) trae una OP sin
  retenciones
- **THEN** su Retención es 0 y no el valor de la fila anterior del listado

### Requirement: Totales por proveedor
El reporte SHALL mostrar como Sub-Totales y Total Proveedor `TOTAL_DEBE`, `TOTAL_HABER` y `TOTAL_SALDO`
que calcula `PROC_CTACTEPROVEEDOR_IMPUTACION` (suma de debe, suma de haber y su diferencia por
proveedor y tipo de imputación), no el saldo de la última fila.

#### Scenario: Proveedor con facturas totalmente pagadas
- **WHEN** se emite el reporte en Flores para SUC. DE DOMINGO WEHBE en noviembre de 2026 (debe 98.000,
  haber 98.000)
- **THEN** el Total Saldo del proveedor es 0,00 (hoy Flores muestra 38.000,00)

### Requirement: Limpieza de la tabla de trabajo
`PROC_CTACTEPROVEEDOR_IMPUTACION` SHALL borrar de `SEMI_CTA_CTE_PROVEEDOR` las filas de su `COD_FILTRO`
después de devolver la última fila, sin tocar las de otros `COD_FILTRO`.

#### Scenario: Emisión completa del reporte
- **WHEN** el reporte termina de leer `PROC_GET_CTA_CTE_PROV_IMPU_FMT`
- **THEN** `SELECT COUNT(*) FROM SEMI_CTA_CTE_PROVEEDOR WHERE COD_FILTRO = <el de esa emisión>` da 0

#### Scenario: Dos emisiones simultáneas
- **WHEN** dos usuarios emiten el reporte a la vez
- **THEN** cada emisión lee y borra solo las filas de su propio `COD_FILTRO`

### Requirement: Misma cadena en Flores
En Flores, el reporte `cuentaCorrienteProveedorPorImputacion` SHALL leer el webservice
`PROC_GET_CTA_CTE_PROV_IMPU_FMT`, con los mismos objetos de base que DESARROLLO salvo
`SALDO_INICIAL_PROVEEDOR`, que conserva la versión de Flores.

#### Scenario: Comparación de versiones después del pase
- **WHEN** se compara `HASH(RDB$PROCEDURE_SOURCE)` de `PROC_GET_CTA_CTE_PROV_IMPU_FMT`,
  `PROC_CTACTEPROVEEDOR_IMPUTACION` y `CTA_CTE_PROVEEDOR_IMPUTACION` entre flores-test y DESARROLLO
  (los tres se aplican desde los mismos scripts del change)
- **THEN** los tres coinciden
- **AND** `DET_CTA_CTE_PROV_IMPUTACION` y `PROC_GET_RETENCIONES_MOVI` de flores-test tienen los mismos
  parámetros de entrada y salida (`RDB$PROCEDURE_PARAMETERS`) que en DESARROLLO
- **AND** `SALDO_INICIAL_PROVEEDOR` de flores-test conserva su hash previo

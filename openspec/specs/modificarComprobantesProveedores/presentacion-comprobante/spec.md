# presentacion-comprobante Specification

## Purpose

Define qué partes del comprobante de proveedor se muestran en el formulario de modificación y cómo se formatean sus importes, según la configuración numérica del cliente.

## Requirements

### Requirement: Solapa Conceptos oculta
El tab Conceptos (`CONTROL_FORM_111122797`) MUST quedar oculto y `GRIDCONCEPTOS` no se carga al seleccionar un comprobante. Las solapas Artículos, Cuotas y Archivos PDF y XML siguen visibles.

#### Scenario: Comprobante con conceptos
- **WHEN** se carga un comprobante que tiene renglones de conceptos de compra
- **THEN** no se muestra la solapa Conceptos ni se invoca `PROC_GET_CONC_X_COD_COMP_PRO`

### Requirement: Totales de cabecera con formato de moneda
Los totales del comprobante (Neto, No gravado, Exento, Iva, Impuesto, Percep. Iva, Percep. Imp., Redondeo, Total) SHALL mostrarse en controles con la clase `jk_Moneda`, cargados con el valor numérico sin formatear por JS.

#### Scenario: Cliente con coma decimal
- **WHEN** se carga un comprobante con `TOTAL` 1234.5
- **THEN** el control de Total lo muestra con el separador decimal y el símbolo de moneda de la configuración, y `.val()` devuelve el número sin formato

### Requirement: Columnas numéricas de grilla con formato numérico
Las columnas de importes y cantidades de `GRIDARTICULOS` (`CANTIDAD`, `IMPORTE`, `NETO`, `IVA`, `IMPUESTO`, `TOTAL`, `NO_GRAVADO`, `EXENTO`, `PERCEPCION_IVA`, `PERCEPCION_IMPUESTO`), la columna `IMPORTE` de `GRILLA_CUOTAS` y las columnas de importe de `GRILLA_DIVISION` SHALL llevar la clase `jk_Numero`, sin formateo por JS en `GRIDARTICULOS_ONPINTARCELDA` ni en la carga de cuotas.

#### Scenario: Grilla de artículos
- **WHEN** se carga `GRIDARTICULOS`
- **THEN** los importes se muestran con el formato numérico de la configuración y `GRIDARTICULOS_ONPINTARCELDA` devuelve el valor sin transformarlo

# alicuotas-factura-proveedor Specification

## Purpose

Define cómo se calculan los montos de las alícuotas del comprobante de proveedor que se generan al cerrar
la carga en `ordenescompra` (1002011537), para que el IVA, el impuesto y las percepciones que llegan al
comprobante definitivo y al asiento coincidan con lo cargado en la grilla sin pasos manuales.

## Requirements

### Requirement: Monto de cada alícuota según su tipo al cerrar la carga

Al presionar `btnCerrar` (`BTNCERRAR_CLICK`), el webservice `insSemiDetAlicuotas`
(`PROC_INSERT_SEMI_DET_PROV_ALI`) SHALL insertar en `SEMI_DET_COMP_PROV_ALICUOTAS`, por cada línea de
`SEMI_DET_COMPROBANTES_PROV` con `NETO > 0` y sin alícuotas previas, una fila por alícuota que liquida
automáticamente, con `MONTO_IVA` según el tipo de la alícuota:

- `ES_IVA = 1` y `ES_PERCEPCION = 0`: el `IVA` de la línea.
- `ES_IVA = 0` y `ES_PERCEPCION = 0`: el `IMPUESTO` de la línea.
- `ES_IVA = 1` y `ES_PERCEPCION = 1`: el `PERCEP_IVA` calculado para esa alícuota por
  `JKMT_TOTAL_IMP_ART_PROV_NU` (artículo) o `PROC_TOTAL_IMP_CONCEPTO_PROV` (concepto).
- `ES_IVA = 0` y `ES_PERCEPCION = 1`: el `PERCEP_IMPUESTO` calculado de la misma forma.

`IVA_BASE` MUST seguir siendo el `NETO` de la línea. La firma del procedure (`PCOD_COMPROBANTE_PROV`,
`ES_NETO` → `ERROR`, `RESULTADO`) MUST NOT cambiar.

#### Scenario: Boleta de honorarios con solo alícuota de impuesto

- **WHEN** en `FACTURACIONPROVEEDORES` se carga una línea de un artículo de honorarios cuyo proveedor
  liquida solo una alícuota de impuesto (no IVA) y la grilla `GRILLA_ARTICULOS` muestra `IMPUESTO` = 137,50
  e `IVA` = 0, y se presiona `btnCerrar`
- **THEN** la fila de `SEMI_DET_COMP_PROV_ALICUOTAS` de esa alícuota queda con `MONTO_IVA` = 137,50
- **AND** `PROC_SET_SEMI_PROV_ACT_TOTALES` deja `SEMI_COMPROBANTES_PROVEEDORES.IMPUESTO` = 137,50
- **AND** el pie del formulario (`calcularTotales` vía `getSemiTotalesAlicuotasComprte`) sigue mostrando
  `impuesto` = 137,50

#### Scenario: Línea con IVA e impuesto

- **WHEN** una línea tiene una alícuota de IVA y una de impuesto, con `IVA` = 210 e `IMPUESTO` = 30 en la
  grilla, y se presiona `btnCerrar`
- **THEN** la alícuota de IVA queda con `MONTO_IVA` = 210 y la de impuesto con `MONTO_IVA` = 30
- **AND** `SEMI_COMPROBANTES_PROVEEDORES` queda con `IVA` = 210 e `IMPUESTO` = 30

#### Scenario: Línea solo con IVA (sin regresión)

- **WHEN** una línea tiene solo una alícuota de IVA con `IVA` = 210 y se presiona `btnCerrar`
- **THEN** la alícuota queda con `MONTO_IVA` = 210, igual que antes del cambio

#### Scenario: Percepción

- **WHEN** el proveedor liquida una percepción (`ALICUOTAS.PERCEPCION = 1`) sobre la línea
- **THEN** la alícuota de percepción queda con `MONTO_IVA` igual al `PERCEP_IVA` o `PERCEP_IMPUESTO` que
  devuelve la función de alícuotas para esa alícuota, no con el `IVA` de la línea

### Requirement: El impuesto llega al asiento sin reeditar alícuotas

Al grabar (`btnGrabar` → `grabarFacturaProveedor`) un comprobante cerrado sin pasar por "Editar
alícuotas", `DET_COMPROBANTES_PROV_ALICUOTAS.IMPORTE`, `COMPROBANTES_PROVEEDORES.IMPUESTO` y el asiento
generado por `GENERAR_ASIENTO_PROV` SHALL reflejar el impuesto mostrado en la grilla.

#### Scenario: Grabar sin editar alícuotas

- **WHEN** se cierra y graba la boleta de honorarios del primer escenario sin abrir `btnEditarAlicuotas`
- **THEN** `COMPROBANTES_PROVEEDORES.IMPUESTO` = 137,50
- **AND** el asiento del comprobante incluye los 137,50 de impuesto

#### Scenario: Editar alícuotas sigue funcionando

- **WHEN** después de `btnCerrar` el usuario modifica la base de una alícuota en "Editar alícuotas"
  (`setSemiDetComprteAlicuota` → `PROC_SET_SEMI_DET_COMP_PROV_ALI`)
- **THEN** el `MONTO_IVA` se recalcula como hoy (base × porcentaje / 100 para alícuotas de tipo
  `Porcentaje`) y prevalece sobre el valor generado al cerrar

### Requirement: Cálculo por línea con varias alícuotas

`JKMT_TOTAL_IMPORTE_ART_PROV` (desde el total) y `JKMT_TOTAL_IMPORTE_ART_PROV_NET` (desde el neto) SHALL
devolver el `NETO_TOTAL` de la línea una sola vez, e `IVA`/`IMPUESTO`/percepciones como la suma de cada
alícuota calculada sobre ese neto según su tipo. Su firma MUST NOT cambiar.

#### Scenario: Precio con IVA incluido, IVA + impuesto

- **WHEN** el artículo `LEFBOV1.4` liquida IVA 10% e impuesto 2% para el proveedor y la grilla calcula una
  línea con total 2.897.998,95 (`JKMT_TOTAL_IMPORTE_ART_PROV`)
- **THEN** devuelve `NETO_TOTAL` = 2.587.499,06, `IVA` = 258.749,91 e `IMPUESTO` = 51.749,98 (±0,01; la
  diferencia de redondeo se ajusta en el `IVA`, como hoy)
- **AND** la grilla `GRILLA_ARTICULOS` muestra esos valores en las columnas `IVA` e `Impuesto`

#### Scenario: Desde el neto, IVA + impuesto

- **WHEN** el mismo artículo se calcula desde un neto de 1.000.000 (`JKMT_TOTAL_IMPORTE_ART_PROV_NET`)
- **THEN** devuelve `NETO_TOTAL` = 1.000.000, `IVA` = 100.000 e `IMPUESTO` = 20.000

#### Scenario: Una sola alícuota (sin regresión)

- **WHEN** el artículo liquida una sola alícuota (solo IVA o solo impuesto)
- **THEN** ambos procedures devuelven los mismos valores que antes del cambio

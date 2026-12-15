# movimientos_fondos/recibo-fiscal-honduras Specification

## Purpose

Exponer, vía procedures existentes de JK3 (extendidos donde hace falta), el contrato de datos que
un reporte web fiscal Honduras necesita para imprimir el recibo de un movimiento de fondos con el
mismo formato, rótulos y contenido que hoy emite el sistema Delphi (`ReporteReciboZHondurasNuevo`).

## Requirements

### Requirement: Cabecera del comprobante fiscal
El procedure `CONS_RECIBO_MOVIMIENTO_ENCAB(COD_MOVIMIENTO_FONDO)` SHALL devolver, para un
movimiento de fondos dado, el encabezado de empresa/sucursal (`EMP_RAZON_SOCIAL`, `EMP_CUIT`,
`SUC_NOMBRE`/`SUC_DIRECCION`, todo desde `EMPRESAS`/`SUCURSALES`, no hardcodeado), los datos de
cliente (`CLI_NOMBRE`, `CLI_NRO_DOCUMENTO` como "ID/RTN"), el alias del cajero (`USUARIO`), y el
número de recibo (`MOVI_NRO_COMPROBANTE`, ya devuelto hoy sin cambios) -- este campo ya viene
almacenado en `MOVIMIENTOS_FONDOS.NRO_COMPROBANTE` con el formato fiscal completo de 3 segmentos
(ej. `Z-0001-00140344`), por lo que no requiere ninguna transformación adicional (se verificó
contra datos reales que el segmento medio no se deriva de `COD_TALONARIO` -- no aplica el formato
de 4 segmentos de `PROC_NRO_COMPROBANTE_HONDURAS`, que es exclusivo de comprobantes fiscales
factura/NC/ND).

#### Scenario: Movimiento de fondos con número de recibo propio
- **WHEN** se invoca `CONS_RECIBO_MOVIMIENTO_ENCAB` para un `COD_MOVIMIENTO_FONDO` cuyo `MOVIMIENTOS_FONDOS.NRO_COMPROBANTE` está cargado
- **THEN** el procedure devuelve ese valor tal cual en `MOVI_NRO_COMPROBANTE`, junto con los campos de empresa/sucursal/cliente

#### Scenario: Instancia sin el precompilador Honduras
- **WHEN** se invoca `CONS_RECIBO_MOVIMIENTO_ENCAB` en una instancia sin `PRJ_HONDURAS` (los 4 reportes que ya lo consumen: `reporteReciboCaja`, `reporteReciboCajaTicket_BellVille`, `reporteReciboCaja_SepeliosCielo`, `reporteReciboDeCobroTepic`)
- **THEN** el procedure devuelve exactamente las mismas columnas y valores que devuelve hoy, sin ningún cambio de comportamiento

### Requirement: Propuesta, parcela, manzana y localidad
Cuando el movimiento de fondos (o la `COMPROBANTES` vinculada por `COD_MOVIMIENTO_FONDO`) tiene una
propuesta asociada, `CONS_RECIBO_MOVIMIENTO_ENCAB` SHALL devolver (bajo `PRJ_HONDURAS`, misma
lógica que `PROC_REP_FACTURACION_ENCAB`) `COMP_PROPUESTA` (legajo de la propuesta), `COMP_PARCELA`
(legajo de la parcela) y `COMP_PARCELA_MANZANA` (nombre de la manzana), y SHALL devolver
`COMP_LOCALIDAD` desde `COMPROBANTES.LOCALIDAD`.

#### Scenario: Movimiento con propuesta asociada
- **WHEN** el movimiento (o su `COMPROBANTES` vinculada) tiene `COD_PROPUESTA` cargado
- **THEN** el reporte imprime "Propuesta: `<COMP_PROPUESTA>` `<COMP_PARCELA>` `<COMP_PARCELA_MANZANA>`"

#### Scenario: Movimiento sin propuesta asociada
- **WHEN** no hay `COD_PROPUESTA` disponible (ni en el movimiento ni en la `COMPROBANTES` vinculada)
- **THEN** `COMP_PROPUESTA`, `COMP_PARCELA` y `COMP_PARCELA_MANZANA` quedan `NULL` y el reporte omite esa línea

### Requirement: Fecha en formato fiscal Honduras
El reporte (armado manualmente por el desarrollador, fuera de este change) SHALL imprimir la
fecha del comprobante -- tomada de `MOVI_FECHA` de `CONS_RECIBO_MOVIMIENTO_ENCAB` -- como
"`<día>` DE `<mes en letras, minúsculas>` `<año>`" (ej. "16 DE septiembre 2026"). Esta regla es de
presentación (formato de fecha en el diseñador Stimulsoft), no requiere ningún campo nuevo del
procedure.

#### Scenario: Fecha de un comprobante de septiembre
- **WHEN** `MOVI_FECHA` = 2026-09-16
- **THEN** el reporte imprime "Fecha: 16 DE septiembre 2026"

### Requirement: Detalle del movimiento y total recibido
El procedure `CUOTAS_IMPUTADAS_MOV(COD_MOVIMIENTO_FONDO)` SHALL listar, para el movimiento de
fondos, el/los renglón(es) de concepto (campo `DESCRIPCION`): un renglón por cada cuota/crédito
asociado cuando existen, o -- si no hay ninguno -- una única línea con
`MOVIMIENTOS_FONDOS.CONCEPTO`. `CONS_RECIBO_MOVIMIENTO_ENCAB` SHALL mostrar como "Total Recibido"
el `MOVI_TOTAL` de la cabecera.

#### Scenario: Movimiento con un solo renglón de detalle (sin cuotas/créditos asociados)
- **WHEN** el movimiento no tiene cuotas ni créditos asociados
- **THEN** `CUOTAS_IMPUTADAS_MOV` devuelve una única fila con `MOVIMIENTOS_FONDOS.CONCEPTO` y el "Total Recibido" coincide con `MOVI_TOTAL`

#### Scenario: Movimiento con más de un renglón de detalle (cuotas/créditos)
- **WHEN** el movimiento tiene más de una cuota/crédito asociado
- **THEN** `CUOTAS_IMPUTADAS_MOV` devuelve un renglón por cada uno y el "Total Recibido" sigue coincidiendo con `MOVI_TOTAL`

### Requirement: Importe total en letras
`CONS_RECIBO_MOVIMIENTO_ENCAB` ya calcula `IMPORTE_LETRAS` (vía `MONTO_IMPORTE_EN_LETRAS_Y_DEC` +
`PROC_CAPITALIZAR_TEXTO`). El procedure SHALL envolverlo, bajo el precompilador `PRJ_HONDURAS`
(mismo patrón que ya usa `PROC_REP_FACTURACION_ENCAB`), con el formato
`"LPS " + IMPORTE_LETRAS + " ***************"`.

#### Scenario: Total con centavos, instancia Honduras
- **WHEN** `MOVI_TOTAL` es 5075.14 y `PRJ_HONDURAS` está activo
- **THEN** el procedure devuelve el importe en letras envuelto como "LPS Cinco mil setenta y cinco con Catorce/100 ***************"

#### Scenario: Instancia sin el precompilador Honduras
- **WHEN** `PRJ_HONDURAS` no está activo
- **THEN** `IMPORTE_LETRAS` se devuelve sin el envoltorio `"LPS ... ***"`, igual que hoy

### Requirement: Forma de pago y datos asociados
`CONS_RECIBO_MOVIMIENTO_ENCAB` SHALL agregar (bajo `PRJ_HONDURAS`, mismo patrón que
`PROC_REP_FACTURACION_ENCAB`) columnas de salida nuevas obtenidas vía
`LIST_DET_CUPONCHEQUEDOC_X_MOVIF(COD_MOVIMIENTO_FONDO)`: `NRO_CHEQUE`, `NUMERO_TARJETA`,
`DESCRIP_GENERICO`, `NRO_GENERICO`, `OBSERVACIONES` y `NRO_PROVISORIO_VEND`, y SHALL marcar
exactamente uno de los casilleros Efectivo/Cheque/T.C. según esta prioridad: si `NRO_CHEQUE` no es
vacío -> Cheque; si no y `NUMERO_TARJETA` no es vacío -> T.C.; si ambos son vacíos -> Efectivo.
Cuando el casillero marcado es Cheque o T.C., el procedure SHALL devolver `DESCRIP_GENERICO`
(banco/tarjeta) y `NRO_GENERICO` (número) para que el reporte los imprima junto al casillero.

#### Scenario: Pago en efectivo
- **WHEN** el movimiento asociado tiene `NRO_CHEQUE` y `NUMERO_TARJETA` vacíos
- **THEN** el reporte marca el casillero "Efectivo" y no imprime banco/tarjeta ni número

#### Scenario: Pago con tarjeta
- **WHEN** el movimiento asociado tiene `NUMERO_TARJETA` no vacío y `NRO_CHEQUE` vacío
- **THEN** el reporte marca el casillero "T/C" e imprime `DESCRIP_GENERICO` y `NRO_GENERICO` (ej. "CREDOMATIC POS" / "Nro.7566")

#### Scenario: Pago con cheque
- **WHEN** el movimiento asociado tiene `NRO_CHEQUE` no vacío
- **THEN** el reporte marca el casillero "Cheque" e imprime `DESCRIP_GENERICO` y `NRO_GENERICO` asociados al cheque

### Requirement: Observaciones y recibo provisional opcionales
`CONS_RECIBO_MOVIMIENTO_ENCAB` SHALL devolver `OBSERVACIONES` y `NRO_PROVISORIO_VEND` (como
"Recibo provisional No.") cuando el movimiento de fondos asociado los tiene cargados en
`LIST_DET_CUPONCHEQUEDOC_X_MOVIF`, y SHALL devolverlos vacíos cuando no, para que el reporte deje
esas líneas en blanco.

#### Scenario: Movimiento sin observaciones ni recibo provisional
- **WHEN** el movimiento asociado tiene `OBSERVACIONES` y `NRO_PROVISORIO_VEND` vacíos
- **THEN** el reporte imprime las etiquetas "Observaciones:" y "Recibo provisional No.:" sin contenido a la derecha

#### Scenario: Movimiento con observaciones cargadas
- **WHEN** el movimiento asociado tiene `OBSERVACIONES` con texto
- **THEN** el reporte imprime ese texto junto a la etiqueta "Observaciones:"

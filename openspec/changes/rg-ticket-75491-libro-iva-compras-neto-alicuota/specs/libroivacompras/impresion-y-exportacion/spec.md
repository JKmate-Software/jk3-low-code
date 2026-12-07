## ADDED Requirements

### Requirement: El PDF argentino muestra el neto gravado de cada alícuota de IVA

`PROC_GET_IVA_COMPRAS_GRAL` SHALL devolver, para cada columna de alícuota `n` (1 a 15), la columna
`NETO_ALICUOTAn` con la suma del `NETO` de las líneas del comprobante (`DET_COMPROBANTES_PROVEEDORES`)
a las que apunta una alícuota de esa columna marcada como IVA (`DET_COMPROBANTES_PROV_ALICUOTAS.ES_IVA
= 1`, alícuota no percepción). En las columnas que en el período no son de IVA (percepciones,
retenciones, otros impuestos) `NETO_ALICUOTAn` SHALL ser NULL en todas las filas. En las notas de
crédito el neto SHALL salir en negativo, igual que `MONTO_ALICUOTAn`. Las columnas de salida
existentes SHALL mantener nombre, tipo y valor.

`LIST_LIBRO_IVA_COMPRA_ARG_FMT` SHALL devolver `NETO_ALICUOTA1..6` formateadas con
`FORMATO_IMPORTES_CON_SEP`: en las filas de título (`TIPO_BANDA = 7`) el texto `'Neto '` seguido de la
descripción de la alícuota; en detalle (`0`), subtotal/transporte (`5`) y total general (`4`) el
importe correspondiente; NULL en las columnas que no son de IVA.

El reporte `SR_Libro_IVA_Compra_ARG` SHALL mostrar, en cada una de sus seis columnas de alícuota,
`NETO_ALICUOTAn` en un primer renglón y `MONTO_ALICUOTAn` en un segundo renglón de la misma fila,
en hoja A4 apaisada. Los demás campos de la fila (fecha, código, número, razón social, sigla,
documento, neto, no gravado, exento, otros impuestos y total) SHALL alinearse con el primer renglón.

#### Scenario: Comprobante con una alícuota de IVA y percepción

- **WHEN** en una base con `PRJ_ARGENTINA` el operador imprime (botón `CONTROL_FORM_10080841`) el
  libro de octubre 2026 que incluye la factura A-0724-00003121 de La Gallega (neto 53.231,57, IVA 21
  11.178,63, percepción de IVA 1.596,95)
- **THEN** en la columna "IVA 21" de esa fila se ve 53.231,57 arriba y 11.178,63 abajo, y en la
  columna de percepción de IVA el renglón de arriba queda vacío y abajo se ve 1.596,95

#### Scenario: Comprobante con dos alícuotas de IVA

- **WHEN** el libro incluye la factura A-1340-00822284 de AMX Argentina (neto 252.390,18: 136.382,76
  al 21 % y 116.007,42 al 27 %)
- **THEN** la columna "IVA 21" muestra 136.382,76 / 28.640,38 y la columna "IVA 27" muestra
  116.007,42 / 31.322,00, y la suma de los netos por alícuota coincide con la columna Neto

#### Scenario: Totales del período

- **WHEN** el operador imprime cualquier período
- **THEN** la fila "Total General:" muestra en cada columna de IVA la suma del neto arriba y la del
  impuesto abajo, y la suma de los netos por alícuota de IVA coincide con el total de la columna Neto
  salvo comprobantes con una misma línea en dos alícuotas de IVA

#### Scenario: Nota de crédito

- **WHEN** el período incluye una nota de crédito con IVA 21
- **THEN** su neto e impuesto de la columna "IVA 21" se ven en negativo y restan en el total

### Requirement: La paginación del PDF argentino corresponde a las filas de dos renglones

`LIST_LIBRO_IVA_COMPRA_ARG_FMT` SHALL cortar página (fila "Subtotal", título y "Transporte
anterior:") cada 20 filas cuando existe el precompilador `PRJ_ARGENTINA` en `TABLA_PRECOMPILADORES`,
y cada 41 filas en cualquier otro caso, como antes del cambio. El valor de "Transporte anterior:" de
cada página SHALL ser igual al "Subtotal" de la página previa.

#### Scenario: Libro argentino de más de una página

- **WHEN** en una base con `PRJ_ARGENTINA` el operador imprime un período con más de 20 comprobantes
- **THEN** cada hoja termina con la fila "Subtotal", la siguiente empieza con el título de columnas y
  "Transporte anterior:" con los mismos importes, y ningún título ni transporte cae en mitad de una
  hoja

### Requirement: Fuera de Argentina el PDF conserva el formato anterior

Sin `PRJ_ARGENTINA` (hoy, las bases con `PRJ_CHILE`), el botón Imprimir SHALL invocar el reporte
genérico `SR_Libro_IVA_Compra`, que SHALL
mostrar las mismas columnas, posiciones y paginación que tenía `SR_Libro_IVA_Compra_ARG` antes de
este cambio (un renglón por fila, sin neto por alícuota).

#### Scenario: Libro de IVA en Valles Unidos

- **WHEN** en una base con `PRJ_CHILE` el operador imprime el Libro de IVA o el de Honorarios
- **THEN** el PDF sale igual que antes del cambio: un renglón por comprobante, 41 filas por hoja,
  sin columnas de neto por alícuota

## MODIFIED Requirements

### Requirement: El Total General del PDF incluye el total de Exento

El SP `LIST_LIBRO_IVA_COMPRA_ARG_FMT`, que alimenta los reportes `SR_Libro_IVA_Compra_ARG` y
`SR_Libro_IVA_Compra`, SHALL devolver en la fila de `TIPO_BANDA` = 4 ("Total General:") la
columna `EXENTO` con la suma de `EXENTO` de todos los comprobantes del detalle, formateada con
`FORMATO_IMPORTES_CON_SEP` igual que `NETO_IVA`, `NO_GRAVADO` y `TOTAL` de esa misma fila.

El valor SHALL coincidir con el que muestra la fila "Transporte anterior:" de la última página más
el exento de los comprobantes de esa página. Los parámetros de entrada del SP SHALL mantenerse sin
cambios; sus columnas de salida existentes también (puede sumar columnas nuevas).

#### Scenario: Período con comprobantes exentos

- **WHEN** el operador imprime el libro (botón `CONTROL_FORM_10080841`, "Imprimir") para un período
  y empresa con comprobantes de `EXENTO` distinto de cero
- **THEN** la fila "Total General:" del PDF muestra en la columna Exento la suma del exento del
  período, con separador de miles y decimales

#### Scenario: Período sin comprobantes exentos

- **WHEN** el operador imprime el libro para un período en el que ningún comprobante tiene exento
- **THEN** la fila "Total General:" muestra `0,00` en la columna Exento, no la celda vacía

### Requirement: La exportación a Excel respeta el libro elegido

El evento `click` de `BTN_EXPORTAR` (función `BTN_EXPORTAR_CLICK`) SHALL enviar
`ES_LIBRO_HONORARIOS = 1` al webservice de consulta cuando está tildado el radio
`#rbLibroHonorario` ("Libro de Honorario"), con el mismo criterio que ya aplican "Imprimir" y la
carga de la grilla. Con "Libro de IVA" tildado, o sin ninguno, SHALL omitir el parámetro (el SP lo
toma como 0).

El parámetro SHALL enviarse solo a los webservices que lo declaran: `PROC_GET_LIBRO_IVA_COMPRAS`
(rama por defecto, p. ej. `PRJ_CHILE`) y `PROC_GET_IVA_COMPRAS_GRAL` (`PRJ_ARGENTINA`). Bajo
`PRJ_FUTURO` (`PROC_GET_LIBRO_IVA_COMPRAS_FUT`, que no lo declara) la llamada SHALL quedar igual que
hoy.

El nombre del archivo exportado y de su hoja SHALL depender del libro elegido, en todas las
instalaciones (no depende del webservice): con `#rbLibroHonorario` tildado,
`libro_honorarios_compras.xlsx` y hoja "Libro Honorarios Compras"; en cualquier otro caso,
`libro_iva_compras.xlsx` y hoja "Libro IVA Compras", como hoy.

Las columnas del Excel SHALL ser las que devuelve el webservice, sin `IVA`, `IMPUESTO`, `SIGLA` ni
`TIPO_FACTURA_PARAGUAY`, en el orden del SP. Con `PRJ_ARGENTINA` eso incluye `NETO_ALICUOTA1..15`
(nombre técnico, entre `DESC_ALICUOTAn` y `MONTO_ALICUOTAn`); en las demás instalaciones las columnas
no cambian.

#### Scenario: Exportar el libro de honorarios

- **WHEN** el operador tilda "Libro de Honorario", elige período y empresa y presiona Exportar
- **THEN** se descarga `libro_honorarios_compras.xlsx` (hoja "Libro Honorarios Compras") con solo
  comprobantes de tipos con `TIPOS_COMPROBANTES.LIBRO_HONORARIOS = 1` (en VU y PF, el tipo `BH`),
  los mismos que muestra el PDF de honorarios del mismo período

#### Scenario: Exportar el libro de IVA

- **WHEN** el operador tilda "Libro de IVA" (o no tilda ninguno) y presiona Exportar
- **THEN** se descarga `libro_iva_compras.xlsx` (hoja "Libro IVA Compras") con los comprobantes de
  tipos con `IVA_COMPRAS = 1`, igual que hoy

#### Scenario: Excel argentino con neto por alícuota

- **WHEN** en una base con `PRJ_ARGENTINA` el operador presiona Exportar
- **THEN** el Excel trae, además de las columnas de antes, `NETO_ALICUOTA1..15`, con el neto de cada
  alícuota de IVA y vacías en las columnas que no son de IVA

#### Scenario: Instalación Futuro

- **WHEN** existe el precompilador `PRJ_FUTURO` y el operador presiona Exportar
- **THEN** la llamada a `PROC_GET_LIBRO_IVA_COMPRAS_FUT` no incluye `ES_LIBRO_HONORARIOS` y los datos
  del Excel salen igual que antes del cambio; el nombre del archivo y de la hoja siguen el libro
  elegido

### Requirement: El título del PDF corresponde al libro elegido

El botón Imprimir (`CONTROL_FORM_10080841`) SHALL invocar el reporte `SR_Libro_IVA_Compra_ARG` cuando
existe `PRJ_ARGENTINA` y `SR_Libro_IVA_Compra` en el resto (hoy `PRJ_CHILE`). En ambos casos SHALL
enviar el parámetro `NOMBRE_REPORT = 'SR_Libro_Honorarios_Compra_ARG'` cuando está tildado
`#rbLibroHonorario`, y `NOMBRE_REPORT = 'SR_Libro_IVA_Compra_ARG'` en cualquier otro caso.

`PROC_ENCAB_REPORT_CONTABLE` SHALL devolver `TITULO = 'LIBRO DE HONORARIOS'` para
`NOMBRE_REPORT = 'SR_Libro_Honorarios_Compra_ARG'` y `TITULO = 'LIBRO IVA COMPRAS'` para
`NOMBRE_REPORT = 'SR_Libro_IVA_Compra_ARG'`, sin depender de los precompiladores instalados. Su firma
(parámetros de entrada y columnas de salida) SHALL mantenerse sin cambios, y los títulos de los demás
valores de `NOMBRE_REPORT` SHALL quedar iguales.

#### Scenario: Libro de IVA en Valles Unidos

- **WHEN** en una base con `PRJ_VALLE_UNIDOS` el operador tilda "Libro de IVA" y presiona Imprimir
- **THEN** se abre `SR_Libro_IVA_Compra` y el PDF se titula "LIBRO IVA COMPRAS"

#### Scenario: Libro de Honorarios

- **WHEN** el operador tilda "Libro de Honorario" y presiona Imprimir
- **THEN** el PDF se titula "LIBRO DE HONORARIOS" y trae solo comprobantes de tipos con
  `LIBRO_HONORARIOS = 1`

#### Scenario: Libro de IVA en Argentina

- **WHEN** en una base con `PRJ_ARGENTINA` el operador tilda "Libro de IVA" y presiona Imprimir
- **THEN** se abre `SR_Libro_IVA_Compra_ARG` (dos renglones por alícuota) titulado "LIBRO IVA COMPRAS"

#### Scenario: Otro reporte contable

- **WHEN** se invoca `PROC_ENCAB_REPORT_CONTABLE` con `NOMBRE_REPORT = 'sr_libro_mayor'`
- **THEN** devuelve `TITULO = 'Libro Mayor'`, igual que antes del cambio

### Requirement: El encabezado de la columna del documento es el mismo en todas las páginas

`LIST_LIBRO_IVA_COMPRA_ARG_FMT` SHALL devolver en la columna `CUIT` de todas las filas de título
(`TIPO_BANDA = 7`) el tipo de documento del país que devuelve `PROC_GET_TIPO_DOC_PRJ`, tanto en la
primera página como en las siguientes. Los parámetros de entrada del SP SHALL mantenerse sin cambios.

#### Scenario: Libro de más de una página en Chile

- **WHEN** el operador imprime un libro que ocupa más de una página en una base con `PRJ_CHILE`
- **THEN** el encabezado de la columna del documento dice "RUT" en todas las páginas

#### Scenario: Libro de más de una página en Argentina

- **WHEN** el operador imprime un libro de más de 20 comprobantes en una base con `PRJ_ARGENTINA`
- **THEN** el encabezado de la columna del documento dice "CUIT" en todas las páginas

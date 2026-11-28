# proc_consulta_isr_tepic/consulta-isr Specification

## Purpose

Reporte de ISR por contrato de Tepic (`PROC_CONSULTA_ISR_TEPIC`), que coincide con lo informado por
Intelisis para las ventas migradas, y las tablas permanentes que lo alimentan (`ISR_AJUSTES`,
`ISR_ABONOS_MIG`).

## Requirements

### Requirement: Ajustes del ejercicio por contrato
La base SHALL tener la tabla `ISR_AJUSTES` (`COD_CONTRATO`, `EJERCICIO`, `CONCEPTO`, `IMPORTE`,
`OBSERVACIONES`, `FECHA_ALTA`), con PK (`COD_CONTRATO`, `EJERCICIO`, `CONCEPTO`). `CONCEPTO` es el
nombre de una columna de salida de `PROC_CONSULTA_ISR_TEPIC`, e `IMPORTE` es lo que el SP le resta a
esa columna en el ejercicio de `FECHA_HASTA`.

#### Scenario: Carga inicial del ejercicio 2025
- **WHEN** se consulta `ISR_AJUSTES` después de la carga
- **THEN** tiene 3.444 filas con `EJERCICIO` 2025, iguales en contrato, concepto e importe a `TMP_ISR_AJUSTES`

### Requirement: Movimientos de cobro migrados de Intelisis
La base SHALL tener la tabla `ISR_ABONOS_MIG` con los movimientos `CONCLUIDO` de Intelisis que aplican
los documentos de cada propuesta. Cada fila trae su fecha, su tipo (`MOV`), el tipo del documento
aplicado (`MOV_DOC`), el importe en pesos y el crédito JK (`COD_CREDITO`). Hay una fila por renglón de
`MIG_CXCD`, sin repetir.

#### Scenario: Copia de la fuente del cruce
- **WHEN** se consulta `ISR_ABONOS_MIG` después de la carga
- **THEN** tiene 1.252.761 filas, con los mismos `COUNT(*)` y `SUM(IMPORTE)` por `MOV` y `ORIGEN_CRED` que `TMP_ABONOS_MIG_MOV`, y ningún (`ID_MOV`, `RENGLON`, `RENGLONSUB`) repetido

### Requirement: Reporte de ISR por contrato
`PROC_CONSULTA_ISR_TEPIC(FECHA_HASTA, FECHA_CORTE)` SHALL devolver una fila por contrato con crédito,
con las mismas columnas y reglas que `TMP_PROC_COBROS_ACT` v10. En ventas migradas (< 01/01/2026), lee
los abonos y las bonificaciones de `ISR_ABONOS_MIG` y resta los ajustes de `ISR_AJUSTES` del ejercicio
de `FECHA_HASTA`.

#### Scenario: Igual a la copia validada contra Intelisis
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` y `TMP_PROC_COBROS_ACT('2025-12-31', '2024-12-31')`
- **THEN** los dos devuelven 21.363 filas, y la suma de cada columna de importe coincide (diferencia menor a 0,01)

#### Scenario: Casos testigo
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`
- **THEN** el crédito 114951 (BR2013) informa `ABONOS_TOTAL_ANT` 6.412,93 y `ABONOS_TOTAL_ANIO_ACT` 112,07; el contrato de CEN6475 (134037) `ABONOS_TOTAL_ANIO_ACT` 9.397,72 y `BONIFICACIONES_ANIO_ACT` 352,34; y MA9946 mantiene `SALDO_TOTAL` 108.612,00

#### Scenario: Independiente de los objetos TMP_
- **WHEN** se consulta `RDB$DEPENDENCIES` de `PROC_CONSULTA_ISR_TEPIC`
- **THEN** no figura ningún objeto con prefijo `TMP_`

### Requirement: Folio fiscal por artículo del contrato
En los contratos de ventas migradas (anteriores al 01/01/2026), `PROC_CONSULTA_ISR_TEPIC` SHALL
informar en `FACTURA_CFDI` el UUID (`MIG_CFD`, módulo VTAS) de la venta 'Financiamiento' de
`MIG_VENTA` cuyo `VVICSFCONTRATODARTICULO` es el artículo del contrato. El artículo sale de
`DET_COMPROBANTES` del comprobante del contrato. El artículo ATAU-5000 de JakeMate SHALL buscarse
como ATAU-4820, que es su código en Intelisis.

#### Scenario: Propuesta con varios productos
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` y una propuesta migrada tiene varios contratos
- **THEN** cada contrato informa en `FACTURA_CFDI` el folio de la venta de su propio artículo, y no el mismo folio para todos

#### Scenario: Contrato ATAU-5000
- **WHEN** el artículo del contrato en `DET_COMPROBANTES` es ATAU-5000
- **THEN** `FACTURA_CFDI` es el folio de la venta 'Financiamiento' con `VVICSFCONTRATODARTICULO` = 'ATAU-4820'

#### Scenario: Igual al Excel de Intelisis
- **WHEN** se compara la salida de `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` contra `TMP_ISR_V2_EXCEL` sin la copia CXC de CEN6267
- **THEN** las 21.367 filas tienen un renglón del Excel con el mismo `MOVID`, el mismo artículo y el mismo folio

#### Scenario: Sin cambios en el resto del reporte por el folio
- **WHEN** se compara la salida del SP con el folio por artículo contra la anterior para `('2025-12-31', '2024-12-31')`
- **THEN** la suma de cada columna de importe de los contratos con crédito es la misma; solo cambia `FACTURA_CFDI`

### Requirement: Contratos de contado de $1 informados por Intelisis
`PROC_CONSULTA_ISR_TEPIC` SHALL incluir, aunque no tengan crédito, los contratos de contado 129644
(MA8796), 129819 (MA8824), 134083 (BR4273) y 137194 (BR4737). Son el segundo producto, de $1, de
propuestas financiadas, y Intelisis los informa con su propio folio. Su `SALDO_TOTAL` SHALL ser 0.
Ningún otro contrato sin crédito SHALL entrar al reporte.

#### Scenario: Los 4 contratos aparecen
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`
- **THEN** devuelve 21.367 filas, y los contratos 129644, 129819, 134083 y 137194 salen con el folio de su renglón en el Excel, `TOTAL_DEL_PRODUCTO` 1 y `SALDO_TOTAL` 0

#### Scenario: Otro contrato sin crédito
- **WHEN** un contrato sin crédito no es uno de esos 4
- **THEN** no aparece en el resultado, igual que antes

### Requirement: Estatus de otorgamiento a la fecha de corte

El reporte SHALL informar en `ESTATUS_OTORGAMIENTO` el estatus de cada contrato **a la fecha
`FECHA_HASTA`**, en este orden:

1. Un contrato cancelado, con fecha de baja nula o anterior o igual a `FECHA_HASTA`, se informa como
   "Otorgado".
2. Si no, un contrato cuyo primer servicio es posterior a `FECHA_HASTA` se informa como "No Otorgado".
3. En los demás casos, el estatus de otorgamiento del contrato, sin saltos de línea ni espacios al
   principio o al final. Un contrato sin servicios conserva su estatus.

El cambio no modifica ninguna otra columna del reporte.

#### Scenario: Servicio realizado después del corte
- **WHEN** un contrato vigente tiene hoy estatus "Otorgado" o "Parcialmente Otorgado" y su primer
  servicio es posterior a `FECHA_HASTA` (por ejemplo CEN5711, servicio del 26/01/2026, con
  `FECHA_HASTA` 31/12/2025)
- **THEN** el reporte lo informa como "No Otorgado"

#### Scenario: Contrato cancelado hasta el corte
- **WHEN** un contrato está cancelado y su fecha de baja es nula o anterior o igual a `FECHA_HASTA`
  (por ejemplo MA10269, sin fecha de baja, o MA7545, baja del 31/12/2025)
- **THEN** el reporte lo informa como "Otorgado", aunque el contrato tenga cargado otro estatus de
  otorgamiento

#### Scenario: Contrato cancelado después del corte
- **WHEN** un contrato se canceló después de `FECHA_HASTA` y no tiene servicios hasta esa fecha (por
  ejemplo MA9946, baja del 15/01/2026)
- **THEN** el reporte no lo informa como cancelado-otorgado: aplica la regla del primer servicio o su
  estatus ("No Otorgado")

#### Scenario: Contrato otorgado sin servicios cargados
- **WHEN** un contrato tiene estatus "Otorgado" y no tiene ningún servicio cargado (por ejemplo un
  contrato migrado CONCLUIDO)
- **THEN** el reporte lo sigue informando como "Otorgado"

#### Scenario: Descripción con salto de línea
- **WHEN** el estatus de otorgamiento del contrato es el código 5, `'Parcialmente Otorgado'` con
  CR/LF al final
- **THEN** el reporte informa `Parcialmente Otorgado` sin el salto de línea

#### Scenario: Sin cambios en el resto del reporte
- **WHEN** se ejecuta el reporte con `FECHA_HASTA` 31/12/2025 y `FECHA_CORTE` 31/12/2024
- **THEN** la cantidad de filas (21.367) y la suma de cada columna de importe no cambian respecto de
  la versión anterior

### Requirement: Ventas de contado fuera del reporte

`PROC_CONSULTA_ISR_TEPIC` SHALL omitir los contratos de contado de cualquier fecha de venta. Un
contrato es de contado si su crédito cumple las dos condiciones:

- la condición de venta tiene plazo 0 meses;
- tiene 3 cuotas activas (no anuladas, número de cuota mayor a 0) o menos.

Los 4 contratos sin crédito del requirement "Contratos de contado de $1 informados por Intelisis"
SHALL seguir saliendo.

#### Scenario: Venta de contado de 2026
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2026-01-31', '2025-12-31')`
- **AND** un contrato de enero de 2026 tiene la condición de venta 68 "CONTADO CTTO" sin cuotas, por ejemplo 142314 o 144982
- **THEN** el contrato no aparece en el resultado

#### Scenario: Los 20 contratos de enero de 2026
- **WHEN** se compara la salida de `PROC_CONSULTA_ISR_TEPIC('2026-01-31', '2025-12-31')` contra la anterior (21.621 filas)
- **THEN** devuelve 21.601 filas
- **AND** las 20 que faltan son los contratos de `workspace/isr/ISR Enero 2026.xlsx`
- **AND** ninguna fila con fecha de venta desde el 01/01/2026 tiene `PLAZO` 0

#### Scenario: Venta financiada de 2026
- **WHEN** un contrato de 2026 tiene una condición de venta con plazo mayor a 0
- **THEN** sigue apareciendo en el resultado, igual que antes

#### Scenario: Ventas migradas sin cambios
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`
- **THEN** devuelve 21.367 filas
- **AND** la suma de cada columna de importe es la misma que antes del cambio

### Requirement: Fecha de baja por contrato en ventas migradas
En ventas migradas (< 01/01/2026), `PROC_CONSULTA_ISR_TEPIC` SHALL informar en `FECHA_BAJA` y
`FECHACANCELACION` la última fecha de las ventas 'Cancelacion Contrato' / 'Cancela Contrato SS' de
`MIG_VENTA` en estatus `CONCLUIDO` del artículo del contrato. Si no hay del artículo exacto, usa las
del mismo prefijo de 5 caracteres que ningún otro contrato de la propuesta tenga como artículo. Sin
ninguna, informa la `FECHA_BAJA` de `CONTRATOS`.

#### Scenario: Propuesta con un solo contrato cancelado
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`
- **AND** la propuesta 98128 tiene cancelado solo el contrato 119848 (ATAU-4200), con la cancelación 718251 del 11/04/2022
- **THEN** 119848 sale con `FECHA_BAJA` y `FECHACANCELACION` 11/04/2022
- **AND** los vigentes 119846 (LOCAL-0061) y 119847 (SERV-0018) salen con `FECHA_BAJA` y `FECHACANCELACION` nulas

#### Scenario: Cancelación anulada en Intelisis
- **WHEN** la única cancelación del artículo de un contrato en `MIG_VENTA` tiene `ESTATUS` 'CANCELADO' (por ejemplo los contratos vigentes de la propuesta 82019)
- **THEN** el reporte no la usa, y el contrato sale con la `FECHA_BAJA` de `CONTRATOS`

#### Scenario: Prefijo compartido con un artículo propio
- **WHEN** la propuesta 7146 tiene la cancelación de ATAU-4200, que es el artículo de su contrato cancelado, y el contrato 13170 (ATAU-5000) sigue vigente
- **THEN** 13170 no toma esa fecha por el prefijo `ATAU-`

#### Scenario: Varias cancelaciones del mismo artículo
- **WHEN** el contrato 103699 (SERV-0010) tiene cancelaciones `CONCLUIDO` del 14/03, 16/03 y 29/03/2022
- **THEN** sale con `FECHA_BAJA` y `FECHACANCELACION` 29/03/2022

#### Scenario: Sin cambios en importes ni en cantidad de filas
- **WHEN** se compara la salida de `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` contra la anterior al cambio
- **THEN** devuelve 21.367 filas y la suma de cada columna de importe es la misma
- **AND** ningún contrato con estado VIGENTE en `CONTRATOS` sale con `FECHA_BAJA`, salvo los que tienen una cancelación `CONCLUIDO` de su artículo en `MIG_VENTA` (91575, 107103, 133820), si entran al reporte

### Requirement: Artículo y agrupación del contrato
Para todas las ventas, `PROC_CONSULTA_ISR_TEPIC` SHALL informar en `TIPO_CONTRATO` los artículos
(`COD_ARTICULO`) de `DET_COMPROBANTES` del comprobante del contrato, sin repetir, ordenados por código
y separados por ", ". En `CATEGORIA` SHALL informar la descripción de `AGRUPACIONES` de esos artículos
(`ARTICULOS.COD_SUBGRUPO` -> `SUBGRUPOS.COD_AGRUPACION`), sin repetir, en el orden del primer artículo
de cada agrupación. Las dos columnas son `VARCHAR(1000)`.

#### Scenario: Contrato con un solo artículo
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`
- **AND** el comprobante del contrato tiene solo el artículo `SERV-0007`
- **THEN** el contrato sale con `TIPO_CONTRATO` = 'SERV-0007' y `CATEGORIA` = 'SERVICIOS FUNERARIOS'

#### Scenario: Comprobante con varios artículos
- **WHEN** el comprobante del contrato tiene los artículos `SERV-0005` y `ATAU-4820`
- **THEN** el contrato sale con `TIPO_CONTRATO` = 'ATAU-4820, SERV-0005' y `CATEGORIA` = 'URNAS, SERVICIO CREMACION'

#### Scenario: Igual a Intelisis en ventas migradas
- **WHEN** se cruza el resultado de `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` con `TMP_ISR_INTELSIS` en los contratos cuyo comprobante tiene un solo artículo
- **THEN** `TIPO_CONTRATO` y `CATEGORIA` son iguales a los de Intelisis, salvo el artículo `ATAU-5000`, que Intelisis informa como `ATAU-4820` (misma agrupación, 'URNAS')

#### Scenario: Sin cambios en filas ni importes
- **WHEN** se ejecuta `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` después del cambio
- **THEN** devuelve las mismas 21.367 filas, con la misma suma de `SALDO_TOTAL`, `IMPORTECANCELACIONSINIVA` e `IMPORTECANCELACIONIVA` que antes

### Requirement: Contratos cedidos en JakeMate

Si un contrato tiene trámites de cesión en JakeMate (motivo con `ES_TRANFERENCIA_CONTRATO = 1`)
con fecha <= `FECHA_HASTA`, `PROC_CONSULTA_ISR_TEPIC` SHALL informar, según el último:
`CESION` = nuevo titular; `ESTATUS_PRODUCTOS_CESION` = estatus de otorgamiento actual + fecha de
otorgamiento `dd/mm/aaaa`; `ESTATUS_OTORGAMIENTO` = "Otorgado", con prioridad sobre el estatus al
corte.

#### Scenario: Contrato cedido antes de la fecha hasta
- **WHEN** el contrato 7499 tiene el trámite 294 (CESION VOLUNTARIA) con fecha anterior o igual a
  `FECHA_HASTA`, y en ese trámite se insertó en `ORDEN` 1 a BENITEZ ARIAS MARIA EUGENIA
- **THEN** el reporte informa `CESION` = `BENITEZ ARIAS MARIA EUGENIA`, `ESTATUS_PRODUCTOS_CESION` =
  `Parcialmente Otorgado` seguido de su fecha de otorgamiento y `ESTATUS_OTORGAMIENTO` = `Otorgado`

#### Scenario: Varias cesiones hasta la fecha hasta
- **WHEN** un contrato tiene más de un trámite de cesión con fecha anterior o igual a `FECHA_HASTA`
  (por ejemplo 7499: trámite 293 JUICIO INTESTAMENTARIO y 294 CESION VOLUNTARIA)
- **THEN** `CESION` informa el nuevo titular del último trámite (294)

#### Scenario: Trámite sin titular insertado en ORDEN 1
- **WHEN** el último trámite de cesión no tiene una fila `Inserción` en `ORDEN` 1 para el contrato,
  porque solo reordenó titulares (por ejemplo el trámite 396 del contrato 15624)
- **THEN** `CESION` informa el titular actual en `ORDEN` 1 de `CONTRATOS_CLIENTES` (GOMEZ TORRES
  CLAUDIA ELIZABETH)

#### Scenario: Contrato sin fecha de otorgamiento
- **WHEN** un contrato cedido en JakeMate no tiene `FECHA_DE_OTORGAMIENTO`
- **THEN** `ESTATUS_PRODUCTOS_CESION` informa solo el estatus de otorgamiento actual (por ejemplo
  `No Otorgado`)

#### Scenario: Cesión posterior a la fecha hasta
- **WHEN** la única cesión de un contrato en JakeMate tiene fecha posterior a `FECHA_HASTA` (por
  ejemplo cualquier cesión de 2026 con `FECHA_HASTA` 31/12/2025)
- **THEN** el reporte no la tiene en cuenta: `CESION`, `ESTATUS_PRODUCTOS_CESION` y
  `ESTATUS_OTORGAMIENTO` salen igual que sin el trámite

#### Scenario: Cesiones de Intelisis sin cambios
- **WHEN** un contrato tiene una cesión migrada de Intelisis (`MIG_CONTRATO.IDCONTRATOCD`) y ninguna
  cesión de JakeMate hasta `FECHA_HASTA`
- **THEN** `CESION`, `ESTATUS_PRODUCTOS_CESION` y `ESTATUS_OTORGAMIENTO` salen como antes del cambio

#### Scenario: Reporte al cierre de 2025 sin cambios
- **WHEN** se ejecuta el reporte con `FECHA_HASTA` 31/12/2025 y `FECHA_CORTE` 31/12/2024
- **THEN** la cantidad de filas (21.367), la suma de cada columna de importe y los valores de
  `CESION`, `ESTATUS_PRODUCTOS_CESION` y `ESTATUS_OTORGAMIENTO` no cambian respecto de la versión
  anterior

#### Scenario: Importes y filas sin cambios en 2026
- **WHEN** se ejecuta el reporte con una `FECHA_HASTA` de 2026
- **THEN** la cantidad de filas y la suma de cada columna de importe son las mismas que con la
  versión anterior; solo cambian las tres columnas de cesión y otorgamiento de los contratos cedidos

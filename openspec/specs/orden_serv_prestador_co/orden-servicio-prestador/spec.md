# orden-servicio-prestador Specification

## Purpose

Imprimir desde JK3 la Orden de Servicio al Prestador (Colombia): la autorización que recibe el prestador con los datos
del servicio de sepelio, del fallecido, de la entidad autorizada, los artículos autorizados y el valor total.

## Requirements

### Requirement: Selección de órdenes por comprobante o por lote
`PROC_REP_ORD_SERV_PRESTADOR_CO(COD_COMPROBANTE_PROVEEDOR, FILTRO)` SHALL devolver las órdenes de
`COMPROBANTES_PROVEEDORES` según estas reglas:
- Si `FILTRO` no es nulo, las órdenes cuyo `COD_COMPROBANTE_PROVEEDOR` esté en `TABLA_TEMPORAL_FILTRO` con
  `CLAVE_UNICA = COD_COMPROBANTE_PROVEEDOR` y `FILTRO = :FILTRO`, ignorando `COD_COMPROBANTE_PROVEEDOR`.
- Si `FILTRO` es nulo, solo la orden con ese `COD_COMPROBANTE_PROVEEDOR`.

El SP MUST NOT escribir en `TABLA_TEMPORAL_FILTRO` ni en ninguna otra tabla.

#### Scenario: Orden puntual
- **WHEN** se invoca con `COD_COMPROBANTE_PROVEEDOR` de la orden O-0001-00036620 y `FILTRO` nulo
- **THEN** todas las filas devueltas tienen `COD_COMP_PROV` igual a ese `COD_COMPROBANTE_PROVEEDOR`

#### Scenario: Lote por filtro
- **WHEN** `TABLA_TEMPORAL_FILTRO` tiene dos órdenes con `FILTRO = N` y se invoca con `FILTRO = N`
- **THEN** se devuelven filas de las dos órdenes y de ninguna otra

#### Scenario: Ambos parámetros nulos
- **WHEN** se invoca con `COD_COMPROBANTE_PROVEEDOR` y `FILTRO` nulos
- **THEN** no se devuelve ninguna fila

### Requirement: Contrato de columnas de salida
Cada fila SHALL traer estas columnas:
- **Claves:** `COD_COMP_PROV` (el `COD_COMPROBANTE_PROVEEDOR` de la orden; Firebird no admite una salida con el mismo nombre que el parámetro de entrada), `COD_EMPRESA` (de `TIPOS_COMPROBANTES`) y `ORDEN_PAR`.
- **Servicio:** `CODIGO`, `FECHA_SERVICIO` (DATE), `TIPO_SERVICIO` y `VENDEDOR`.
- **Fallecido:** `NOMBRE_COMPLETO`, `NRO_DOCUMENTO` y `FECHA_FALLECIMIENTO`.
- **Entidad:** `RAZON_SOCIAL` (de `PROVEEDORES`), `CONVENIO_ARTICULO`, `DOMICILIO_SALA`, `LOCALIDAD_MISA` y
  `LOCALIDAD_CEMENTERIO`.
- **Pie:** `NRO_COMPROBANTE`, `USUARIO_FINALIZO_SERV` y `TOTAL` (numérico).
- **Detalle:** `DETALLE_IZQ` y `DETALLE_DER`.

Los datos de servicio y fallecido SHALL salir del `COD_SERVICIO_SEPELIO` del primer artículo de
`LIST_SERV_SEPELIO_PRESTADOR_ART`. Los del servicio se toman de `PROC_GET_DATOS_SERVICIO_CALLE` y los del fallecido de
la primera fila de `PROC_GET_EXTINTOS_SERV_SEPELIO`. La columna MUST llamarse `LOCALIDAD_CEMENTERIO`, no la grafía
Delphi `LOCALIDAD_CEEMENTERIO`.

#### Scenario: Cabecera repetida
- **WHEN** una orden devuelve varias filas
- **THEN** todas tienen los mismos valores en las columnas de clave, servicio, fallecido, entidad y pie, salvo `ORDEN_PAR`

### Requirement: Artículos en dos columnas alternadas
Los artículos de `LIST_SERV_SEPELIO_PRESTADOR_ART`, en el orden en que los devuelve ese SP, SHALL repartirse así:
- El 1.º, 3.º, 5.º, etc. van en `DETALLE_IZQ` y el 2.º, 4.º, etc. en `DETALLE_DER`.
- Cada fila lleva un par, numerado con `ORDEN_PAR` desde 1.
- Con una cantidad impar de artículos, la última fila trae `DETALLE_DER` nulo.

#### Scenario: Tres artículos
- **WHEN** la orden tiene los artículos A, B y C
- **THEN** se devuelven dos filas: (`ORDEN_PAR`=1, A, B) y (`ORDEN_PAR`=2, C, NULL)

### Requirement: Total autorizado
`TOTAL` SHALL ser la suma de `PRECIO_COSTO` de todos los artículos de la orden y repetirse en cada fila de esa orden.

#### Scenario: Orden 01209583
- **WHEN** se invoca para O-0001-00036620
- **THEN** `TOTAL` = 2461000.00

#### Scenario: Orden 01209599
- **WHEN** se invoca para O-0001-00036644
- **THEN** `TOTAL` = 3790000.00 y la orden se imprime aunque `USUARIO_FINALIZO_SERV` sea nulo

### Requirement: Orden sin artículos
Una orden seleccionada sin artículos SHALL devolver exactamente una fila con:
- Las columnas de `COMPROBANTES_PROVEEDORES`, `PROVEEDORES` y `TIPOS_COMPROBANTES` completas.
- Las columnas de detalle, servicio, fallecido y entidad que dependen del servicio en NULL.
- `ORDEN_PAR` = 1 y `TOTAL` = 0.

#### Scenario: Sin artículos
- **WHEN** se invoca para una orden sin filas en `LIST_SERV_SEPELIO_PRESTADOR_ART`
- **THEN** se devuelve una sola fila con `TOTAL` = 0 y `DETALLE_IZQ`/`DETALLE_DER` nulos

### Requirement: Impresión del Reporte Web
El Reporte Web SHALL usar como único dataset el webservice `PROC_REP_ORD_SERV_PRESTADOR_CO`; el logo y la razón social
de la empresa salen de `INFO_EMPRESA` (empresa de la sesión). El reporte SHALL:
- Agruparse por `COD_COMP_PROV` con salto de página entre órdenes.
- Mostrar los rótulos del PDF de referencia: Servicio Nro., Fecha de Prestación, DATOS DEL FALLECIDO, ENTIDAD AUTORIZADA,
  TIPO SERVICIO AUTORIZADO, Nro. Orden Proveedor, Funcionario Autoriza y Valor Autorizado.
- Formatear con cultura es-CO: `FECHA_SERVICIO` como "d MMMM yyyy" en castellano (ej. "17 noviembre 2025") y `TOTAL` con
  coma decimal y dos decimales (ej. "2461000,00").
- Llevar fijos en el diseño el texto legal del pie de Jardines de Paz, la línea "BOGOTA - POPAYAN / Sitio Web…" y
  "Fm-Cs-0.1 Ver.2".

#### Scenario: Reproducción del PDF de referencia
- **WHEN** se imprime el reporte para O-0001-00036620
- **THEN** el resultado coincide con `Orden 01209583.PDF`: mismos datos, misma distribución de artículos en dos columnas
  y Valor Autorizado "2461000,00"

#### Scenario: Varias órdenes
- **WHEN** se imprime con un `FILTRO` que contiene varias órdenes
- **THEN** cada orden sale en su propia página, con su pie y su total

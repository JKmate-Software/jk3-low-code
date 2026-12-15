## Purpose

Reporte que combina el circuito de compras completo (Nota de Pedido → Orden de Compra → Entrada →
Factura) en una fila por comprobante, calculando los días transcurridos entre etapas, para
detectar demoras entre la requisición y su recepción/facturación.

## ADDED Requirements

### Requirement: Búsqueda del reporte con filtros de fecha, sucursal y proveedor
El formulario `111741696-reporte_proveedores` SHALL exponer los controles `FEC_DESDE_FILTRO`,
`FEC_HASTA_FILTRO` (obligatorios), `CB_SUCURSAL_FILTRO` y `CB_PROVEEDOR_FILTRO` (opcionales), y un
botón `btnBuscar` que al hacer clic ejecuta el webservice `PROC_SEL_COMPRAS_DIAS_TRANSC` vía
`WebserviceJKMT.Ejecutar()` y repuebla la grilla `G_COMPRAS_DIAS_TRANSC` con el resultado. (Nota:
los IDs llevan el sufijo `_FILTRO` — no `FEC_DESDE`/`CB_SUCURSAL` a secas como en la redacción
original — porque el MCP de la plataforma rechaza en silencio la reutilización de un ID recién
liberado por `eliminar_control` en la misma sesión; ver `tasks.md` 3.1.)

#### Scenario: Búsqueda exitosa con solo el rango de fechas
- **WHEN** el usuario completa `FEC_DESDE_FILTRO` y `FEC_HASTA_FILTRO` y hace clic en `btnBuscar`,
  sin fijar `CB_SUCURSAL_FILTRO` ni `CB_PROVEEDOR_FILTRO`
- **THEN** `G_COMPRAS_DIAS_TRANSC` se repuebla con todas las filas cuyo comprobante ancla (Nota de
  Pedido u Orden de Compra, según la sucursal) tiene fecha dentro del rango, de todas las
  sucursales y proveedores

#### Scenario: El rango de fechas es obligatorio
- **WHEN** el usuario hace clic en `btnBuscar` sin completar `FEC_DESDE_FILTRO` o sin completar
  `FEC_HASTA_FILTRO`
- **THEN** el sistema muestra un mensaje de validación (`BSAlert()`) y no ejecuta
  `PROC_SEL_COMPRAS_DIAS_TRANSC`

#### Scenario: Filtro opcional de sucursal y proveedor acota los resultados
- **WHEN** el usuario completa `FEC_DESDE_FILTRO`, `FEC_HASTA_FILTRO` y además fija
  `CB_SUCURSAL_FILTRO` y/o `CB_PROVEEDOR_FILTRO` antes de hacer clic en `btnBuscar`
- **THEN** `G_COMPRAS_DIAS_TRANSC` se repuebla únicamente con las filas cuya sucursal (columna E)
  y/o proveedor (columna J) coinciden con lo seleccionado

### Requirement: Columnas del reporte
La grilla `G_COMPRAS_DIAS_TRANSC` SHALL mostrar, en este orden, las columnas Num de Requisic.,
Fecha de Requisición, Requisitador, Depto., Sucursal, Estatus de Requisic, Num de Orden, Fecha de
Orden, Usuario Compras, Proveedor, Importe OC, Estatus de Orden de Compra, Dias Transc OC, Num de
Entrada, Fecha de Entrada, Importe Entrada, Usuario que registró recepción, Status de Entrada,
Dias Transc EC, Fecha Factura, Num de Factura, Importe. La columna "Fecha Compromiso Entrega" del
adjunto original del ticket queda fuera de alcance y no se incluye.

#### Scenario: La grilla muestra las 22 columnas del alcance, sin Fecha Compromiso Entrega
- **WHEN** `G_COMPRAS_DIAS_TRANSC` se puebla tras una búsqueda
- **THEN** las columnas visibles son exactamente las 22 listadas arriba, en ese orden, y ninguna
  columna corresponde a "Fecha Compromiso Entrega"

### Requirement: Cálculo de Dias Transc OC
`PROC_SEL_COMPRAS_DIAS_TRANSC` SHALL calcular Dias Transc OC como la diferencia en días entre la
fecha de la Orden de Compra y la fecha de origen más antigua entre las Notas de Pedido asociadas a
esa Orden de Compra vía `DET_COMPROBANTES_PROV_ASOC`, salvo en sucursales sin Orden de Compra
propia, donde vale 0 y las columnas Num de Orden, Fecha de Orden, Usuario Compras, Proveedor,
Importe OC y Estatus de Orden de Compra se completan con los datos de la propia Nota de Pedido.

#### Scenario: Sucursal con Orden de Compra propia y un único origen
- **WHEN** una Orden de Compra de sucursal CC o CDE tiene una única Nota de Pedido origen en
  `DET_COMPROBANTES_PROV_ASOC`
- **THEN** Dias Transc OC = fecha de la Orden de Compra menos fecha de esa Nota de Pedido

#### Scenario: Orden de Compra con más de un origen
- **WHEN** una Orden de Compra tiene más de una Nota de Pedido origen en
  `DET_COMPROBANTES_PROV_ASOC`
- **THEN** Dias Transc OC se calcula contra la fecha más antigua entre esas Notas de Pedido origen

#### Scenario: Sucursal sin Orden de Compra propia
- **WHEN** la fila ancla en una Nota de Pedido de una sucursal distinta de CC o CDE
- **THEN** Dias Transc OC = 0, y Num de Orden, Fecha de Orden, Usuario Compras, Proveedor, Importe
  OC y Estatus de Orden de Compra muestran los datos de esa misma Nota de Pedido

#### Scenario: Requisición de sucursal con Orden de Compra propia, todavía sin Orden de Compra
- **WHEN** la fila ancla en una Nota de Pedido de sucursal CC o CDE que aún no tiene ninguna Orden
  de Compra asociada
- **THEN** Dias Transc OC, Num de Orden, Fecha de Orden, Usuario Compras, Proveedor, Importe OC y
  Estatus de Orden de Compra quedan vacíos (NULL)

### Requirement: Cálculo de Dias Transc EC
`PROC_SEL_COMPRAS_DIAS_TRANSC` SHALL calcular Dias Transc EC como la diferencia en días entre la
fecha de la Entrada (Recepción de Mercadería) y la fecha de origen más antigua entre los
comprobantes (Orden de Compra o Nota de Pedido, según corresponda) asociados a esa Entrada vía
`DET_COMPROBANTES_PROV_ASOC`.

#### Scenario: Entrada con un único origen
- **WHEN** una Entrada tiene un único comprobante origen en `DET_COMPROBANTES_PROV_ASOC`
- **THEN** Dias Transc EC = fecha de la Entrada menos fecha de ese comprobante origen

#### Scenario: Entrada con más de un origen
- **WHEN** una Entrada tiene más de un comprobante origen en `DET_COMPROBANTES_PROV_ASOC`
- **THEN** Dias Transc EC se calcula contra la fecha más antigua entre esos comprobantes origen

#### Scenario: Todavía no se registró la Entrada
- **WHEN** la fila ancla (Orden de Compra o Nota de Pedido) todavía no tiene ninguna Entrada
  asociada
- **THEN** Num de Entrada, Fecha de Entrada, Importe Entrada, Usuario que registró recepción,
  Status de Entrada y Dias Transc EC quedan vacíos (NULL)

#### Scenario: La fila ancla tiene más de una Entrada (entrega parcial)
- **WHEN** una misma Orden de Compra o Nota de Pedido ancla fue recibida en más de una Entrada
  (entrega parcial)
- **THEN** el reporte genera una fila por cada Entrada, repitiendo en cada una las columnas A–N del
  ancla (y de la Orden de Compra, si corresponde)

#### Scenario: Una Entrada tiene más de una Factura (facturación parcial)
- **WHEN** una misma Entrada fue facturada en más de una Factura (facturación parcial)
- **THEN** el reporte genera una fila por cada Factura, repitiendo en cada una las columnas A–T de
  esa fila de Entrada

#### Scenario: Todavía no se registró la Factura
- **WHEN** la Entrada de la fila todavía no tiene ninguna Factura asociada
- **THEN** Fecha Factura, Num de Factura e Importe quedan vacíos (NULL)

### Requirement: Exportación del reporte a Excel
El formulario `111741696-reporte_proveedores` SHALL exponer un botón `btnExportar` que exporta a
Excel el contenido actualmente cargado en `G_COMPRAS_DIAS_TRANSC`, con las mismas 22 columnas
visibles en la grilla.

#### Scenario: Exportar el resultado de una búsqueda
- **WHEN** el usuario ejecutó una búsqueda con `btnBuscar` y luego hace clic en `btnExportar`
- **THEN** el sistema genera un archivo Excel con las filas y columnas actualmente mostradas en
  `G_COMPRAS_DIAS_TRANSC`

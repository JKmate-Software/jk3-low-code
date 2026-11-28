# reclasificar_art_comprobantes_proveedores/correccion-iva-renglones Specification

## Purpose

Permite al operador de IT alinear el desglose de IVA de los renglones de comprobantes de proveedor con la
configuración actual de su artículo, con previsualización, aplicación selectiva y reversión, sin cambiar
totales ni asientos.

## Requirements

### Requirement: Comprobantes alcanzados por los filtros
`PROC_INS_SEMI_CORR_IVA_PROV` SHALL considerar los comprobantes de proveedor no anulados de tipos con `TIPO_COMPROBANTE` 'Factura' y `PASAJE_CONTABLE` = 1 cuya fecha, o la de alguno de sus pagos (contado en `MOVIMIENTOS_FONDOS` o cuota en `CUOTAS_PROVEEDORES`), esté entre `P_FECHA_DESDE` y `P_FECHA_HASTA` inclusive. Los filtros de proveedor, tipo de comprobante, artículo y número son opcionales y se combinan con Y.

#### Scenario: Comprobante fuera de rango con un pago dentro
- **WHEN** una factura del 2026-09-15 tiene una cuota pagada el 2026-10-05 y se previsualiza del 2026-10-01 al 2026-10-31
- **THEN** sus renglones se evalúan

#### Scenario: Fechas obligatorias
- **WHEN** se llama `PROC_INS_SEMI_CORR_IVA_PROV` sin `P_FECHA_DESDE`, sin `P_FECHA_HASTA` o con desde posterior a hasta
- **THEN** devuelve `RESULTADO` 0 con `MENSAJE_ERROR` y no carga nada

#### Scenario: Filtro por artículo
- **WHEN** se previsualiza con `P_COD_ARTICULO` 'COME-0004'
- **THEN** solo se evalúan los renglones con ese artículo

### Requirement: Desglose según la configuración actual del artículo
El desglose esperado de un renglón SHALL calcularse con `JKMT_TOTAL_IMP_ART_PROV_INV` sobre la base `TOTAL - PERCEPCION_IVA - PERCEPCION_IMPUESTO` del renglón, con su artículo actual, el proveedor y la fecha del comprobante. `NETO` = base − IVA − `EXENTO` − `NO_GRAVADO` (absorbe el redondeo). Un renglón está alineado si sus importes y sus filas `ES_IVA` = 1 coinciden (±0.01) con ese desglose; los alineados no se muestran.

#### Scenario: Renglón ya alineado
- **WHEN** un renglón de un artículo con alícuota de compra 77 tiene `NETO` 100, `IVA` 16 y una fila 77 de 16
- **THEN** no aparece en `SEMI_CORR_IVA_RENG_PROV`

#### Scenario: Renglón desalineado
- **WHEN** un renglón de un tipo con IVA no computable tiene `NO_GRAVADO` 116 y su artículo es 'Gravado' con alícuota de compra 77 para ese proveedor
- **THEN** aparece con caso 'CORRIGE' y después `NETO` 100, `IVA` 16, `NO_GRAVADO` 0

### Requirement: Tipos con IVA computable
En comprobantes de tipos con `IVA_NO_COMPUTABLE` nulo o 0, solo SHALL corregirse un renglón cuyo `IVA` actual y cuyo desglose esperado sean 0 (movimientos entre tasa 0%, exento y no gravado). Si el IVA actual o el esperado es distinto de 0, el renglón SHALL quedar excluido con el motivo 'IVA computable: cambiaría el asiento'.

#### Scenario: Exento a tasa 0% en una factura común
- **WHEN** un renglón sin IVA de un tipo computable tiene `EXENTO` 50 y su artículo pasó a alícuota de compra 102
- **THEN** se corrige a `NETO` 50 con una fila 102 de `IMPORTE` 0

#### Scenario: Gravado en un tipo computable
- **WHEN** un renglón sin IVA de un tipo computable tiene un artículo con alícuota 77
- **THEN** queda excluido con el motivo 'IVA computable: cambiaría el asiento'

### Requirement: Tipos con IVA no computable
En comprobantes de tipos con `IVA_NO_COMPUTABLE` = 1, el renglón SHALL corregirse en cualquier dirección solo si el comprobante tiene exactamente un asiento de módulo y, por cada `COD_CUENTA_COMPRA` de los artículos de sus renglones, la suma de `NETO + EXENTO + NO_GRAVADO + IVA` coincide (±0.05) con `DEBE - HABER` de esa cuenta en el asiento. Si no, sus renglones desalineados SHALL quedar excluidos con el motivo de cuenta.

#### Scenario: Factura de construcción
- **WHEN** un renglón de un comprobante de tipo 10941 tiene `NETO` 116 sin IVA y su artículo es 'Gravado' con alícuota 77
- **THEN** se corrige a `NETO` 100 e `IVA` 16 con una fila 77

#### Scenario: Asiento que no cierra por cuenta
- **WHEN** el artículo de un renglón se cambió por otro con distinta `COD_CUENTA_COMPRA` que la del asiento
- **THEN** los renglones desalineados del comprobante quedan excluidos con el motivo 'El asiento no cierra por cuenta de compra'

### Requirement: Renglones excluidos
Un renglón desalineado SHALL quedar excluido, con su motivo y sin modificarse, cuando su `IMPUESTO` o el `IMPUESTO`/percepciones del desglose esperado son distintos de 0, o cuando el desglose no da ninguna alícuota de IVA ni importe exento o no gravado (el proveedor no tiene la alícuota del artículo). No SHALL agregarse tipos de alícuota a `PROVEEDORES_TIPOS_ALICUOTAS`.

#### Scenario: Proveedor sin la alícuota del artículo
- **WHEN** el artículo tiene alícuota de compra 102 pero el proveedor no tiene ese tipo de alícuota
- **THEN** el renglón aparece excluido con el motivo 'El proveedor no tiene la alícuota del artículo' y `PROVEEDORES_TIPOS_ALICUOTAS` no cambia

### Requirement: Previsualización sin efectos
`PROC_INS_SEMI_CORR_IVA_PROV` SHALL cargar los renglones desalineados (a corregir y excluidos) en `SEMI_CORR_IVA_RENG_PROV` con un `FILTRO` nuevo de `GEN_FILTRO_SEMI`, con los importes antes y después, el caso, el motivo y `SELECCION` = 1 en los que se corrigen, y SHALL devolver el `FILTRO`. No SHALL modificar comprobantes, renglones ni filas de alícuota.

#### Scenario: Previsualizar no modifica
- **WHEN** se previsualiza un rango con renglones desalineados
- **THEN** `DET_COMPROBANTES_PROVEEDORES`, `DET_COMPROBANTES_PROV_ALICUOTAS` y `COMPROBANTES_PROVEEDORES` quedan iguales

#### Scenario: Excluidos no seleccionables
- **WHEN** se llama `PROC_SEL_SEMI_CORR_IVA_PROV` con `P_SELECCION` 1 sobre un renglón excluido
- **THEN** su `SELECCION` sigue en 0

### Requirement: Aplicación de los renglones seleccionados
`PROC_UPD_SEMI_CORR_IVA_PROV(P_FILTRO, P_COD_USUARIO)` SHALL aplicar solo los renglones con `SELECCION` = 1 del lote, en una corrida nueva de `CORRECCIONES_IVA_PROV`. Si algún renglón seleccionado ya no tiene los importes de antes o su desglose esperado cambió desde la previsualización, SHALL devolver `RESULTADO` 0 sin aplicar nada.

#### Scenario: Aplicar seleccionados
- **WHEN** se aplican 2 de 3 renglones previsualizados
- **THEN** esos 2 quedan con los importes de después y el tercero no cambia

#### Scenario: Datos cambiados después de previsualizar
- **WHEN** un renglón seleccionado se modificó entre la previsualización y la aplicación
- **THEN** devuelve `RESULTADO` 0 con un mensaje para volver a previsualizar y no aplica ningún renglón

#### Scenario: Lote sin selección
- **WHEN** se aplica un lote sin renglones seleccionados
- **THEN** devuelve `RESULTADO` 0 con `MENSAJE_ERROR`

### Requirement: Importes que no cambian
Al aplicar o deshacer, el `TOTAL` de cada renglón y de su cabecera, las filas de alícuota con `ES_IVA` = 0 y `ASIENTOS_MODULOS`/`DET_ASIENTOS_MODULOS` no SHALL cambiar. La cabecera SHALL ajustar `NETO`, `IVA`, `EXENTO` y `NO_GRAVADO` por la diferencia de cada renglón.

#### Scenario: Renglón con retención
- **WHEN** se corrige un renglón con una fila ISR de `ES_IVA` = 0
- **THEN** la fila de ISR sigue igual y el `TOTAL` del renglón y de la cabecera no cambian

### Requirement: Registro de corridas
Cada aplicación SHALL registrar en `CORRECCIONES_IVA_PROV` el usuario, la fecha y hora, los filtros y los totales (renglones, comprobantes, importe), y por renglón en `CORRECCIONES_IVA_PROV_RENG` los importes antes y después, y en `CORRECCIONES_IVA_PROV_ALI` las filas `ES_IVA` = 1 que tenía antes. `PROC_LIST_CORRECCIONES_IVA_PROV` SHALL listarlas de la más reciente a la más antigua.

#### Scenario: Corrida registrada
- **WHEN** se aplica una corrida de 3 renglones
- **THEN** `PROC_LIST_CORRECCIONES_IVA_PROV` la devuelve primera, con 3 renglones, el usuario y los filtros

### Requirement: Deshacer una corrida
`PROC_DEL_CORRECCION_IVA_PROV(P_COD_CORRECCION_IVA_PROV, P_COD_USUARIO)` SHALL dejar los renglones, sus filas `ES_IVA` = 1 y las cabeceras de la corrida como estaban antes de aplicarla, y marcarla como deshecha. SHALL devolver `RESULTADO` 0 sin cambiar nada si la corrida ya está deshecha o si algún renglón ya no tiene los importes de después.

#### Scenario: Deshacer
- **WHEN** se deshace la última corrida
- **THEN** sus renglones y cabeceras vuelven a los importes previos y recuperan sus filas de IVA anteriores

#### Scenario: Renglón modificado después
- **WHEN** un renglón de la corrida se volvió a corregir en una corrida posterior
- **THEN** devuelve `RESULTADO` 0 indicando que primero hay que deshacer la corrida posterior

### Requirement: Formulario de corrección
El formulario `abm/reclasificar_art_comprobantes_proveedores` SHALL tener filtros (fecha desde y hasta, proveedor, tipo de comprobante, artículo, número), un botón Previsualizar que llena la grilla con el resultado, la selección por fila, un botón Aplicar que pide confirmación con los totales seleccionados e indica que el asiento no cambia, y el historial de corridas con Deshacer, que también pide confirmación. Todo `RESULTADO` distinto de 1 o error de webservice SHALL mostrarse con `BSAlert`.

#### Scenario: Aplicar con confirmación
- **WHEN** el usuario presiona Aplicar con renglones seleccionados
- **THEN** ve la cantidad de renglones y el importe, y la aplicación corre solo si confirma; al terminar se refrescan la previsualización y el historial

#### Scenario: Error del SP visible
- **WHEN** `PROC_INS_SEMI_CORR_IVA_PROV` devuelve `RESULTADO` 0
- **THEN** el formulario muestra `MENSAJE_ERROR` con `BSAlert`

### Requirement: Artículo con código y descripción en el filtro
El SELECT AJAX `selArticulo` del formulario `abm/reclasificar_art_comprobantes_proveedores` SHALL mostrar cada artículo de `PROC_GET_ARTICULOS` como `COD_ARTICULO - DESCRIPCION` (ambos sin espacios sobrantes), ordenado por `DESCRIPCION`, y SHALL permitir buscarlo por el código o por la descripción. El valor elegido SHALL seguir siendo `COD_ARTICULO`, que se envía como `P_COD_ARTICULO` a `PROC_INS_SEMI_CORR_IVA_PROV`.

#### Scenario: Texto del artículo
- **WHEN** el usuario abre `selArticulo`
- **THEN** el artículo 'LIMP-0108' aparece como `LIMP-0108 - GEL SARRIT`

#### Scenario: Búsqueda por código
- **WHEN** el usuario escribe 'AF-0580' en `selArticulo`
- **THEN** la lista ofrece `AF-0580 - CAMARAS INFRAROJAS DE 24 LETS DE 3.5-0019`

#### Scenario: El filtro sigue usando el código
- **WHEN** el usuario elige `LIMP-0108 - GEL SARRIT` y presiona `btnPrevisualizar`
- **THEN** `PROC_INS_SEMI_CORR_IVA_PROV` recibe `P_COD_ARTICULO` 'LIMP-0108' y solo se evalúan renglones de ese artículo

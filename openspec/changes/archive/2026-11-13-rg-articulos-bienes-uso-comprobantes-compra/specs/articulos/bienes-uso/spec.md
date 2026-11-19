## ADDED Requirements

### Requirement: Factura de compra del bien de uso
En la agrupación `Bienes de uso`, el control `nro_comp_compra` SHALL abrir con su botón de búsqueda el
browser `BROW_PROC_LIST_FACT_COMPRA`, que lista con `PROC_LIST_FACT_COMPRA` (`P_CON_LINEAS` = 0) los
comprobantes de proveedor con `ANULADO = 0` cuyo tipo (`TIPOS_COMPROBANTES.TIPO_COMPROBANTE`) es
`Factura` y cuyo número o razón social del proveedor contiene el texto tipeado en el control (sin
texto, todas), de la más reciente a la más antigua.
La factura elegida MUST grabarse en `BIENES_USO.COD_COMPROBANTE_PROVEEDOR` al dar de alta y al
modificar el bien, y su número MUST mostrarse en `nro_comp_compra` al reabrirlo. El botón de limpiar
del control SHALL quitar la factura, y al guardar `COD_COMPROBANTE_PROVEEDOR` queda en NULL.

#### Scenario: Elegir la factura de compra
- **WHEN** el usuario tipea parte del nombre del proveedor en `nro_comp_compra`, busca, elige una de
  sus facturas y guarda el bien
- **THEN** `BIENES_USO.COD_COMPROBANTE_PROVEEDOR` queda con el código de esa factura y, al reabrir, el
  control muestra su número

#### Scenario: Comprobantes anulados u otros tipos
- **WHEN** el usuario busca por el número de una orden de compra o de una factura anulada
- **THEN** el buscador no la lista

#### Scenario: Quitar la factura
- **WHEN** el usuario limpia `nro_comp_compra` en un bien con factura y guarda
- **THEN** `BIENES_USO.COD_COMPROBANTE_PROVEEDOR` queda en NULL

### Requirement: Garantía del bien de uso
En la agrupación `Bienes de uso`, la pestaña "Información para Amortización" SHALL mostrar el
control de fecha `garantia_hasta`, que se graba en la nueva columna `BIENES_USO.GARANTIA_HASTA` (vía
`PROC_GRABAR_BIENES_DE_USO_WEB`) al dar de alta y al modificar, y se carga al reabrir (vía
`PROC_GET_BIEN_USO`). Vaciarlo y guardar MUST dejar la columna en NULL.

#### Scenario: Cargar la garantía
- **WHEN** el usuario carga una fecha en `garantia_hasta` y guarda el bien
- **THEN** `BIENES_USO.GARANTIA_HASTA` queda con esa fecha y, al reabrir, el control la muestra

#### Scenario: Alta de un bien nuevo
- **WHEN** el usuario empieza el alta de un artículo de agrupación `Bienes de uso`
- **THEN** `nro_comp_compra`, `garantia_hasta` y la grilla de comprobantes asociados se ven vacíos

### Requirement: Grilla de comprobantes asociados a la compra
La pestaña "Información para Amortización" SHALL mostrar la grilla `grillaComprobantesAsociados`
("Otros comprobantes de la compra") con las filas de `BIENES_USO_COMP_ASOCIADOS` del bien
(`COD_BIEN_USO` = código del artículo con su prefijo), leídas con `PROC_LIST_COMP_ASOC_BIEN_USO`. Cada
fila es un comprobante de proveedor completo (`ORDEN` NULL) o una de sus líneas, y MUST mostrar número
de comprobante, proveedor, fecha, detalle ("Comprobante completo" o el artículo/concepto de la línea),
total (del comprobante o de la línea), monto asociado y observaciones. Las demás agrupaciones no ven la
grilla. Este change MUST NOT leer ni escribir `CONCEPTOS_COMPRAS_BIENES_USO`.

#### Scenario: Abrir un bien con comprobantes asociados
- **WHEN** el usuario abre un bien de uso que tiene un flete (comprobante completo) y una línea de
  instalación en `BIENES_USO_COMP_ASOCIADOS`
- **THEN** `grillaComprobantesAsociados` muestra esas dos filas con sus datos

### Requirement: Buscador de comprobantes asociados
El control de búsqueda `buscar_comp_asociado` ("Buscar comprobante a asociar") SHALL abrir el browser
`BROW_PROC_LIST_FACT_COMPRA_LIN`, que lista con `PROC_LIST_FACT_COMPRA` (`P_CON_LINEAS` = 1), con el
texto tipeado en el control, las mismas facturas que el buscador de la factura de compra y, debajo de
cada una, sus líneas (por artículo o por concepto). El browser MUST permitir
elegir varias filas. Cada fila elegida se agrega a la grilla con monto = total de la línea, o total
del comprobante si se eligió el comprobante completo. Una fila que ya está en la grilla MUST NOT
agregarse de nuevo; el sistema avisa con `BSAlert`.

#### Scenario: Agregar un comprobante completo y una línea de otro
- **WHEN** el usuario elige el comprobante completo de un flete y una línea de una factura de
  instalación
- **THEN** la grilla suma dos filas: el flete con el total del comprobante y la instalación con el
  total de su línea

#### Scenario: Fila repetida
- **WHEN** el usuario elige una fila que ya figura en la grilla
- **THEN** no se agrega una segunda fila y se muestra un `BSAlert` que lo indica

### Requirement: Edición y quitado de comprobantes asociados
En `grillaComprobantesAsociados` el usuario SHALL poder editar el monto y las observaciones de cada
fila, y quitar la fila seleccionada con el botón "Quitar comprobante". Los cambios se graban recién al
guardar el artículo.

#### Scenario: Monto parcial
- **WHEN** el usuario cambia el monto de una fila de flete a una parte del total y guarda el artículo
- **THEN** `BIENES_USO_COMP_ASOCIADOS.MONTO` de esa fila queda con el valor cargado

#### Scenario: Quitar una fila
- **WHEN** el usuario quita una fila de la grilla y guarda el artículo
- **THEN** esa fila ya no existe en `BIENES_USO_COMP_ASOCIADOS` y las demás filas del bien siguen

### Requirement: Grabado en bloque de los comprobantes asociados
Al dar de alta (`FORM_ONAFTERINSERTRECORD`) y al modificar (`FORM_ONAFTERUPDATERECORD`) un bien de
uso, después de `grabarBienesUsoWeb` y solo si no falló, el sistema SHALL enviar todas las filas de la
grilla en una sola llamada a `PROC_INS_COMP_ASOC_BIEN_USO`, que deja en `BIENES_USO_COMP_ASOCIADOS`
exactamente esas filas para el bien. El SP MUST rechazar todo el grabado (sin cambios en la tabla) y
devolver `RESULTADO = 0` con `MENSAJE_ERROR` si un comprobante no existe o está anulado, si una línea
no existe, si un monto no es mayor que 0, si un comprobante + orden se repite en el bien o si en el
mismo bien se asocian el comprobante completo y una de sus líneas; el formulario muestra el mensaje
con `BSAlert`. Antes de guardar el artículo, `verificarCampos` SHALL validar la grilla con el mismo SP
(`P_SOLO_VALIDAR = 1`, sin grabar) y, si es inválida, MUST frenar el guardado mostrando el
`MENSAJE_ERROR` y dejar el formulario en edición con la grilla como estaba. El SP MUST NOT rechazar un
comprobante o línea por estar asociado a otro bien.

#### Scenario: Alta de un bien con comprobantes asociados
- **WHEN** el usuario da de alta un bien de uso con dos filas en la grilla
- **THEN** el artículo, su fila en `BIENES_USO` y las dos filas de `BIENES_USO_COMP_ASOCIADOS` se
  graban sin error de FK

#### Scenario: Comprobante compartido entre dos bienes
- **WHEN** un flete ya está asociado al bien A con la mitad de su total y el usuario lo agrega al
  bien B con la otra mitad
- **THEN** ambas filas quedan grabadas, cada una con su monto

#### Scenario: Comprobante completo y una de sus líneas
- **WHEN** el usuario guarda un bien con el comprobante completo de una factura y una línea de esa
  misma factura
- **THEN** se muestra el `MENSAJE_ERROR` de `PROC_INS_COMP_ASOC_BIEN_USO`, el artículo no se guarda,
  la tabla del bien queda como antes y el formulario sigue en edición con la grilla cargada

#### Scenario: Monto inválido
- **WHEN** el usuario guarda un bien con una fila de monto 0
- **THEN** se muestra el `MENSAJE_ERROR` de `PROC_INS_COMP_ASOC_BIEN_USO`, el artículo no se guarda,
  `BIENES_USO_COMP_ASOCIADOS` del bien queda como antes y la grilla conserva lo cargado

#### Scenario: Modificar sin tocar la grilla
- **WHEN** el usuario abre un bien con comprobantes asociados, cambia solo la marca y guarda
- **THEN** las filas de `BIENES_USO_COMP_ASOCIADOS` del bien quedan con los mismos datos

### Requirement: Modificar un bien no borra datos que el formulario no maneja
Al modificar un bien de uso, `PROC_GRABAR_BIENES_DE_USO_WEB` MUST conservar el valor grabado de
`COD_TABLA_AMORTIZACION`, `FACTURA`, `POLIZA`, `TIPO_POLIZA`, `COD_ENTIDAD_ASEGURADORA`,
`COD_TIPO_COMPROBANTE_DEP`, `COD_TIPO_COMPROBANTE_DEP_NIF`, `COD_REGLA_DISTRIBUCION` y
`COD_REGLA_DISTRIBUCION_NIF` cuando el parámetro llega vacío, y reemplazarlo cuando llega con valor.
`COD_COMPROBANTE_PROVEEDOR` y `GARANTIA_HASTA` los maneja el formulario y se graban tal cual llegan.
`FORM_ONAFTERUPDATERECORD` SHALL enviar `sel_tipo_comprobante`, `sel_tipo_comprobante_nif`,
`sel_regla_distribucion` y `sel_regla_distribucion_nif` cuando tienen valor, igual que
`FORM_ONAFTERINSERTRECORD`. Las demás columnas se graban como hasta ahora.
Al abrir un bien, `sel_tipo_comprobante`, `sel_tipo_comprobante_nif`, `sel_regla_distribucion` y
`sel_regla_distribucion_nif` SHALL mostrar los valores grabados en `BIENES_USO` (leídos con
`PROC_GET_BIEN_USO`), y quedar vacíos si son NULL.

#### Scenario: Bien con póliza cargada
- **WHEN** el usuario abre y guarda un bien de uso que tiene `POLIZA`, `TIPO_POLIZA` y `FACTURA`
  cargadas en `BIENES_USO`
- **THEN** después de guardar las tres columnas conservan su valor

#### Scenario: Cambio de tipo de comprobante en la modificación
- **WHEN** el usuario elige otro valor en `sel_tipo_comprobante` al modificar un bien y guarda
- **THEN** `BIENES_USO.COD_TIPO_COMPROBANTE_DEP` queda con el valor elegido

#### Scenario: Reabrir con tipo de comprobante grabado
- **WHEN** el usuario abre un bien con `COD_TIPO_COMPROBANTE_DEP` cargado
- **THEN** `sel_tipo_comprobante` muestra ese tipo y, si guarda sin tocarlo, el valor se conserva

#### Scenario: Empleado responsable
- **WHEN** el usuario modifica un bien con empleado responsable
- **THEN** `BIENES_USO.COD_EMPLEADO_RESPONSABLE` sigue grabándose según el requisito "Grabado del
  empleado responsable"

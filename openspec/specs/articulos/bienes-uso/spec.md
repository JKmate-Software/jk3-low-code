# articulos/bienes-uso Specification

## Purpose

Definir el comportamiento de la agrupación "Bienes de uso" del ABM Artículos (`abm/articulos`): qué
datos NIF se muestran y exigen según la configuración de la base, cómo se graba el empleado
responsable y cómo se muestran y calculan el Valor Original y el Valor Residual.

## Requirements

### Requirement: Sección NIF según configuración BUUSANIF
El sistema SHALL leer la macro `BUUSANIF` de `CONFIGURACION_GENERAL` (vía
`PROC_GET_CONFIG_BIENES_USO`, columna `USA_NIF`). Si `USA_NIF = 0`, en la agrupación `Bienes de uso`
el panel "Normas Internacionales" (`CONTROL_FORM_100012921`) MUST quedar oculto y `verificarCampos`
MUST NOT exigir `vida_util_nif` ni `periodo_amort_nif`. Si la macro no existe o vale 1
(`USA_NIF = 1`), el panel se muestra y la validación NIF se mantiene como hasta ahora. Las demás
agrupaciones no cambian.

#### Scenario: Alta de bien de uso en una base sin NIF
- **WHEN** `BUUSANIF` vale 0 y el usuario da de alta un artículo de agrupación `Bienes de uso` con
  todos los datos obligatorios no NIF y sin `vida_util_nif` ni `periodo_amort_nif`
- **THEN** el panel `CONTROL_FORM_100012921` no se ve, `FORM_ONBEFOREINSERTRECORD` no muestra los
  `BSAlert` "Debe cargar la vida util ... Normas Internacionales." ni "Debe seleccionar un Periodo
  Amortizacion ... Normas Internacionales." y el artículo y su fila en `BIENES_USO` se graban, con
  `BIENES_USO.VIDA_UTIL_NIF = 0` y `PERIODO_AMORTIZACION_NIF = 'Mes'` (columnas NOT NULL; los envían
  `FORM_ONAFTERINSERTRECORD`/`FORM_ONAFTERUPDATERECORD` a `grabarBienesUsoWeb` cuando el panel NIF
  oculto quedó vacío)

#### Scenario: Modificación de bien de uso en una base sin NIF
- **WHEN** `BUUSANIF` vale 0 y el usuario abre y guarda un bien de uso existente sin datos NIF
- **THEN** el panel NIF no se ve y `FORM_ONBEFOREUPDATERECORD` completa el guardado sin pedir datos NIF

#### Scenario: Base con NIF o sin la macro
- **WHEN** `BUUSANIF` vale 1 o no existe en `CONFIGURACION_GENERAL`, y el usuario guarda un bien de
  uso sin `vida_util_nif`
- **THEN** el panel NIF se muestra y `verificarCampos` muestra "Debe cargar la vida util para el bien
  de uso correspondiente a Normas Internacionales." y cancela el guardado, como hasta ahora

### Requirement: Grabado del empleado responsable
Al dar de alta (`FORM_ONAFTERINSERTRECORD`) y al modificar (`FORM_ONAFTERUPDATERECORD`) un artículo de
agrupación `Bienes de uso`, el sistema SHALL enviar el valor del control `empleado` como
`COD_EMPLEADO_RESPONSABLE` al webservice `grabarBienesUsoWeb`. Si no hay empleado elegido, el
parámetro MUST omitirse (no se envía `null` explícito).

#### Scenario: Alta con empleado elegido
- **WHEN** el usuario da de alta un bien de uso eligiendo un empleado en `empleado`
- **THEN** `BIENES_USO.COD_EMPLEADO_RESPONSABLE` queda con el `COD_EMPLEADO` elegido y, al reabrir el
  bien, `cargarDatosArticuloBienDeUso` lo muestra seleccionado en `empleado`

#### Scenario: Modificación conserva o cambia el empleado
- **WHEN** el usuario abre un bien de uso con empleado responsable cargado y lo guarda (cambiando o
  no el empleado)
- **THEN** `BIENES_USO.COD_EMPLEADO_RESPONSABLE` queda con el empleado que muestra el combo, sin
  quedar en `NULL`

### Requirement: Valor Original desde el precio de compra
En la agrupación `Bienes de uso`, el control `valor_original` SHALL mostrar
`ARTICULOS.PRECIO_COMPRA`: al abrir un bien existente (`FORM_ONLOADRECORD`/
`cargarDatosArticuloBienDeUso`) y al cambiar `precio_compra` durante la carga. El sistema MUST NOT
forzar `valor_original` a 0 al abrir el registro ni en `verificarCampos`. `valor_original` es solo
de visualización: no se persiste en ninguna columna nueva.

#### Scenario: Abrir un bien de uso existente
- **WHEN** el usuario abre un bien de uso cuyo `ARTICULOS.PRECIO_COMPRA` es mayor que 0
- **THEN** `valor_original` muestra ese mismo importe

#### Scenario: Guardar no pone el Valor Original en cero
- **WHEN** el usuario guarda un bien de uso con precio de compra cargado
- **THEN** después de `verificarCampos` `valor_original` sigue mostrando el precio de compra

### Requirement: Valor Residual automático en el alta según BUPORCRES
El sistema SHALL leer la macro `BUPORCRES` (porcentaje, `VALOR_NUMERICO`) vía
`PROC_GET_CONFIG_BIENES_USO`, que devuelve `PORC_VALOR_RESIDUAL` y
`VALOR_RESIDUAL = P_PRECIO_COMPRA * PORC_VALOR_RESIDUAL / 100` redondeado a 2 decimales. Si hay
porcentaje configurado (mayor que 0), en el **alta** de un artículo de agrupación `Bienes de uso`
el control `valor_residual` MUST completarse con ese `VALOR_RESIDUAL`, recalcularse cada vez que
cambia `precio_compra`, quedar deshabilitado para edición y persistirse en
`ARTICULOS.VALOR_RESIDUAL`. En la modificación de un bien existente, `valor_residual` MUST mostrar
el valor grabado sin recalcularlo y mantiene su comportamiento actual. Sin porcentaje configurado
(macro inexistente, `NULL` o 0), `valor_residual` se comporta como hasta ahora en el alta.

#### Scenario: Alta con 1 % configurado
- **WHEN** `BUPORCRES` vale 1 y el usuario da de alta un bien de uso con `precio_compra` 156331.61
- **THEN** `valor_residual` muestra 1563.32, no se puede editar, y al guardar
  `ARTICULOS.VALOR_RESIDUAL` queda en 1563.32

#### Scenario: Cambio de precio durante el alta
- **WHEN** `BUPORCRES` vale 1, el usuario carga `precio_compra` 1000 y luego lo cambia a 2000 antes
  de guardar
- **THEN** `valor_residual` pasa de 10.00 a 20.00

#### Scenario: Bien de uso existente conserva su residual
- **WHEN** `BUPORCRES` vale 1 y el usuario abre y guarda un bien de uso existente cuyo
  `ARTICULOS.VALOR_RESIDUAL` no es el 1 % de su precio
- **THEN** `valor_residual` muestra el valor grabado y, si el usuario no lo cambia, se conserva

#### Scenario: Base sin porcentaje configurado
- **WHEN** `BUPORCRES` no existe o vale `NULL`/0 y el usuario da de alta un bien de uso
- **THEN** `valor_residual` inicia en 0, es editable y no se recalcula al cambiar el precio

### Requirement: Otras agrupaciones sin cambios
Los artículos de agrupación `Bienes de cambio`, `Servicios` e `Insumos` MUST NOT cambiar de
comportamiento por este change: no consultan `PROC_GET_CONFIG_BIENES_USO` al guardar ni ven
alterados sus validaciones o controles.

#### Scenario: Alta de un bien de cambio
- **WHEN** el usuario da de alta un artículo de agrupación `Bienes de cambio`
- **THEN** las validaciones de `verificarCampos` y el grabado con `grabarBienesCambio` son los mismos
  que antes del change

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

### Requirement: Talonarios de baja del bien de uso
`PROC_GET_BIEN_USO` SHALL devolver en `TALONARIO_BAJA_AMOR` la descripción del talonario
`BIENES_USO.COD_TALONARIO_BAJA_AMOR` y en `TALONARIO_BAJA_AMOR_NIF` la del talonario
`BIENES_USO.COD_TALONARIO_BAJA_AMOR_NIF`, cada una de su propio talonario. Al abrir un bien de uso en
`abm/articulos`, `cargarDatosArticuloBienDeUso` SHALL mostrar seleccionados en los selects `talonario`
y `talonario_nif` los talonarios grabados (o dejarlos vacíos si el bien no tiene). Al modificar el bien
(`FORM_ONAFTERUPDATERECORD` → `grabarBienesUsoWeb`), `BIENES_USO.COD_TALONARIO_BAJA_AMOR` y
`COD_TALONARIO_BAJA_AMOR_NIF` MUST quedar con lo que muestran esos selects: si el usuario no los tocó,
conservan su valor.

#### Scenario: Talonarios normal y NIF distintos
- **WHEN** se ejecuta `PROC_GET_BIEN_USO` para un bien con `COD_TALONARIO_BAJA_AMOR` y
  `COD_TALONARIO_BAJA_AMOR_NIF` distintos
- **THEN** `TALONARIO_BAJA_AMOR` y `TALONARIO_BAJA_AMOR_NIF` devuelven la `DESCRIPCION` de
  `TALONARIOS` de cada uno, distintas entre sí

#### Scenario: Abrir un bien con talonarios cargados
- **WHEN** el usuario abre en `abm/articulos` un bien de uso con los dos talonarios de baja cargados
- **THEN** `talonario` y `talonario_nif` muestran seleccionado cada talonario con su descripción

#### Scenario: Modificar el bien sin tocar los talonarios
- **WHEN** el usuario abre ese bien, cambia otro dato (p. ej. `ubicacion`) y guarda
- **THEN** `BIENES_USO.COD_TALONARIO_BAJA_AMOR` y `COD_TALONARIO_BAJA_AMOR_NIF` conservan sus valores
  y no quedan en `NULL`

#### Scenario: Bien sin talonarios
- **WHEN** el usuario abre un bien de uso sin talonarios de baja
- **THEN** `talonario` y `talonario_nif` quedan vacíos y guardar el bien no carga ningún talonario

# articulos/duplicar-articulo Specification

## Purpose

Permitir, desde el ABM Artículos (`abm/articulos`), crear un artículo nuevo a partir de uno existente
con un código y una descripción nuevos, copiando su configuración (tablas satélite), en todas las
bases de clientes.

## Requirements

### Requirement: Botón "Duplicar Artículo" disponible solo con un artículo guardado
El formulario `abm/articulos` SHALL mostrar el botón `BTN_DUPLICAR_ARTICULO` ("Duplicar Artículo") en
una fila propia arriba de todo el formulario, alineado a la derecha. El botón MUST estar visible y
habilitado solo cuando hay un artículo guardado cargado en modo navegación (`ABMForm.estado == "1"`),
y MUST quedar oculto en los estados vacío (`"0"`), alta (`"2"`) y edición (`"3"`). El duplicar nativo
de la plataforma (`FORM_ONBEFORDUPLICATE`) MUST seguir funcionando como hasta ahora.

#### Scenario: Artículo cargado en navegación
- **WHEN** el usuario abre un artículo existente y el formulario queda en `ABMForm.estado == "1"`
- **THEN** `BTN_DUPLICAR_ARTICULO` se ve en la esquina superior derecha y está habilitado

#### Scenario: Alta o formulario vacío
- **WHEN** el formulario está en `ABMForm.estado` `"0"` o `"2"`
- **THEN** `BTN_DUPLICAR_ARTICULO` no se ve

#### Scenario: Artículo en edición con cambios sin guardar
- **WHEN** el usuario pasa el artículo a edición (`ABMForm.estado == "3"`)
- **THEN** `BTN_DUPLICAR_ARTICULO` no se ve (la duplicación copia lo guardado en la base, no lo que hay
  en pantalla)

### Requirement: Modal de duplicación con código y descripción obligatorios
Al hacer click en `BTN_DUPLICAR_ARTICULO`, el sistema SHALL abrir la modal `MODAL_DUPLICAR` con el
título "Duplicar artículo <COD_ARTICULO origen>", los campos `txtDupCodigo` ("Nuevo código") y
`txtDupDescripcion` ("Nueva descripción") vacíos, y los botones `BTN_DUP_CANCELAR` y
`BTN_DUP_ACEPTAR`. Los campos `txtDupCodigo` y `txtDupDescripcion` y los botones `BTN_DUP_CANCELAR` y
`BTN_DUP_ACEPTAR` MUST poder usarse aunque el ABM esté en navegación. Si alguno de los dos campos está
vacío al aceptar, el formulario MUST mostrar un `BSAlert` y MUST NOT llamar al webservice. Cancelar
MUST cerrar la modal sin cambios.

#### Scenario: Abrir la modal
- **WHEN** el usuario hace click en `BTN_DUPLICAR_ARTICULO` con el artículo `A1` cargado
- **THEN** se abre `MODAL_DUPLICAR` con el título "Duplicar artículo A1" y los dos campos vacíos

#### Scenario: Modal utilizable con el artículo en consulta
- **WHEN** el usuario abre `MODAL_DUPLICAR` con el artículo cargado en navegación (`ABMForm.estado == "1"`)
- **THEN** `txtDupCodigo`, `txtDupDescripcion`, `BTN_DUP_CANCELAR` y `BTN_DUP_ACEPTAR` están habilitados:
  se puede escribir en los campos y los botones responden al click

#### Scenario: Aceptar con un campo vacío
- **WHEN** el usuario hace click en `BTN_DUP_ACEPTAR` con `txtDupCodigo` o `txtDupDescripcion` vacío
- **THEN** se muestra un `BSAlert` indicando el campo faltante, la modal sigue abierta y no se llama a
  `PROC_DUPLICAR_ARTICULOS`

#### Scenario: Cancelar
- **WHEN** el usuario hace click en `BTN_DUP_CANCELAR`
- **THEN** la modal se cierra y el artículo cargado no cambia

### Requirement: Validaciones de PROC_DUPLICAR_ARTICULOS
`PROC_DUPLICAR_ARTICULOS(COD_ARTICULO_ORIG, COD_ARTICULO_NUEVO, PDESC_ARTICULO_NUEVO)` SHALL devolver
`RESULTADO = 0` con un `MENSAJE_ERROR` claro, sin crear ni copiar nada, cuando: el artículo origen no
existe en `ARTICULOS`; el código nuevo viene vacío (o solo espacios); el código nuevo ya existe en
`ARTICULOS`; la descripción nueva viene vacía (o solo espacios); el código nuevo supera 50 caracteres
o la descripción nueva supera 100 caracteres (largos de `ARTICULOS.COD_ARTICULO` y
`ARTICULOS.DESCRIPCION`). Los valores se recortan con `TRIM` antes de validar y de grabar.

#### Scenario: Código nuevo ya existente
- **WHEN** se llama a `PROC_DUPLICAR_ARTICULOS` con un `COD_ARTICULO_NUEVO` que ya existe en `ARTICULOS`
- **THEN** devuelve `RESULTADO = 0`, `MENSAJE_ERROR` "Ya existe un articulo con el codigo <código>." y
  no se inserta ninguna fila (los mensajes del SP van sin tildes, por el juego de caracteres)

#### Scenario: Artículo origen inexistente
- **WHEN** se llama con un `COD_ARTICULO_ORIG` que no está en `ARTICULOS`
- **THEN** devuelve `RESULTADO = 0` con `MENSAJE_ERROR` "No existe el articulo origen <código>."

#### Scenario: Código o descripción vacíos o demasiado largos
- **WHEN** `COD_ARTICULO_NUEVO` o `PDESC_ARTICULO_NUEVO` vienen vacíos, o superan 50 / 100 caracteres
- **THEN** devuelve `RESULTADO = 0` con un `MENSAJE_ERROR` que nombra el campo y no se inserta nada

### Requirement: Duplicación atómica del artículo y sus tablas satélite
Con las validaciones superadas, `PROC_DUPLICAR_ARTICULOS` SHALL insertar en `ARTICULOS` una copia del
origen con el código y la descripción nuevos, y con `FECHA_BAJA`, `CODIGO_BARRA`, `ULTIMA_COMPRA` y
`ULTIMO_MOVIMIENTO` en NULL. Luego MUST copiar, para el código nuevo, las filas del origen en estas
tablas satélite: `ARTICULOS_TIPOS_ALICUOTAS`, `CONFIG_COMISIONES_TEPIC_OT_ART`,
`CONFIG_COMISIONES_TEPIC_UI_ART`, `ARTICULOS_ATRIBUTOS_COMPRAS`, `DET_DATOS_COMISIONES_UI_ART`,
`ARTICULOS_CONDICIONALES`, `ARTICULOS_RET_FUENTES`, `ARTICULOS_REGLAS_CONDICIONALES`,
`PROVEEDORES_ARTICULOS`, `TIPOS_UNIDADES_ARTICULOS`, `TAMANIOS_ARTICULOS`, `PROVEEDORES_ALTERNATIVOS`,
`ORDEN_IMPRESION`, `NIVEL_IMPUTACION`, `FORMAS_FARMAC_ARTICULOS`, `DROGAS_ARTICULOS`,
`DET_LISTAS_PRECIOS_ARTICULOS`, `CLASIF_MERCADOS_ARTICULOS`, `CLASIFICACION_NO_EXCLUYENTE`,
`CLASIFICACION_EXCLUYENTE`, `ARTICULOS_TIPOS_COMPROBANTES`, `ARTICULOS_RET_IVA`, `ARTICULOS_RET_IB`,
`ARTICULOS_RET_GAN`, `ARTICULOS_LISTAS_PRECIOS`, `ARTICULOS_DEPOSITOS_STOCK_MIN`, `ARTICULOS_ACCIONES`
y `ACCIONES_FARMAC_ARTICULOS`. Una tabla de la lista que no existe en la base MUST saltearse sin
error. En `DET_LISTAS_PRECIOS_ARTICULOS`, `NIVEL_IMPUTACION` y `ORDEN_IMPRESION`, cuya clave primaria
no incluye `COD_ARTICULO`, cada fila copiada MUST recibir una clave nueva. Stock, históricos y
movimientos MUST NOT copiarse. Si cualquier paso falla, MUST NOT quedar ninguna fila insertada y el
SP devuelve `RESULTADO = 0` con el error en `MENSAJE_ERROR`. Si todo sale bien devuelve
`RESULTADO = 1`, `COD_ARTICULO` = código nuevo y `CANTIDAD` = total de filas satélite copiadas.

#### Scenario: Duplicación exitosa con listas de precios y alícuotas
- **WHEN** se duplica un artículo de DESARROLLO que tiene filas en `DET_LISTAS_PRECIOS_ARTICULOS` y
  `ARTICULOS_TIPOS_ALICUOTAS`, con un código nuevo libre
- **THEN** devuelve `RESULTADO = 1`, existe el artículo nuevo en `ARTICULOS` con la descripción
  indicada, y tiene en ambas tablas la misma cantidad de filas que el origen (en
  `DET_LISTAS_PRECIOS_ARTICULOS` con `COD_DET_LISTA_PRECIO_ARTICULO` distintos a los del origen)

#### Scenario: Base sin una tabla satélite
- **WHEN** se duplica un artículo en una base donde no existe `PROVEEDORES_ARTICULOS` (p. ej. DESARROLLO)
- **THEN** la duplicación termina con `RESULTADO = 1` copiando las tablas que sí existen

#### Scenario: Descripción con comilla simple
- **WHEN** la descripción nueva es `O'Higgins 2`
- **THEN** el artículo nuevo se crea con `DESCRIPCION = 'O''Higgins 2'` (la comilla se guarda tal cual)

#### Scenario: Falla a mitad de la copia
- **WHEN** la copia de una tabla satélite falla (p. ej. por una restricción)
- **THEN** devuelve `RESULTADO = 0` con el error y no queda ni el artículo nuevo ni ninguna fila
  satélite copiada

### Requirement: El formulario abre el artículo nuevo en edición
Al recibir `RESULTADO = 1` del webservice `PROC_DUPLICAR_ARTICULOS`, el formulario SHALL cerrar
`MODAL_DUPLICAR` y abrir el artículo nuevo (`COD_ARTICULO` devuelto) en modo edición
(`ABMForm.estado == "3"`). Con `RESULTADO = 0`, o si la llamada falla, MUST mostrar `MENSAJE_ERROR`
(o el error de la llamada) con `BSAlert` y dejar la modal abierta con los datos cargados.

#### Scenario: Duplicación exitosa desde el formulario
- **WHEN** el usuario completa código y descripción válidos y hace click en `BTN_DUP_ACEPTAR`
- **THEN** la modal se cierra y el formulario muestra el artículo nuevo en modo edición

#### Scenario: Error devuelto por el SP
- **WHEN** el SP devuelve `RESULTADO = 0`
- **THEN** se muestra `MENSAJE_ERROR` en un `BSAlert`, la modal sigue abierta y el artículo origen
  sigue cargado

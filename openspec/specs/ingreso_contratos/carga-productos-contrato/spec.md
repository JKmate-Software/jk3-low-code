# carga-productos-contrato Specification

## Purpose

Garantizar que la carga de productos y artículos adicionales al pre-contrato en `ingreso_contratos`
solo se ejecute con una cantidad válida y una sola vez por click, evitando errores de conversión y
registros duplicados en `PRE_CONTRATOS_ARTICULOS`, y que un contrato no se guarde como validado sin
medio de cobro.

## Requirements

### Requirement: Validación de cantidad al agregar producto
Al hacer click en `BTN_ASIGNAR` ("Agregar producto"), el sistema SHALL verificar que
`CANTIDAD_CONTRATOS` no esté vacío y contenga un número entero mayor a 0 antes de invocar
`PROC_INS_CONTRATOS_ARTICULOS_IV`. Si la validación falla, el sistema SHALL mostrar un aviso con
`BSAlert()` y MUST NOT invocar el webservice. Si la validación pasa, el sistema SHALL enviar
`CANTIDAD_CONTRATOS` como entero.

#### Scenario: Cantidad vacía
- **WHEN** el usuario deja `CANTIDAD_CONTRATOS` vacío y hace click en `BTN_ASIGNAR`
- **THEN** se muestra un `BSAlert()` indicando que la cantidad es obligatoria y numérica, no se
  invoca `PROC_INS_CONTRATOS_ARTICULOS_IV` y no aparece el error "Input string was not in a correct format"

#### Scenario: Cantidad no numérica, decimal o menor a 1
- **WHEN** `CANTIDAD_CONTRATOS` contiene un valor como `abc`, `1.5`, `0` o `-2` y el usuario hace
  click en `BTN_ASIGNAR`
- **THEN** se muestra el mismo `BSAlert()` y no se invoca `PROC_INS_CONTRATOS_ARTICULOS_IV`

#### Scenario: Cantidad válida
- **WHEN** `CANTIDAD_CONTRATOS` contiene un entero mayor a 0 (ej. `1`) y el usuario hace click en `BTN_ASIGNAR`
- **THEN** se invoca `PROC_INS_CONTRATOS_ARTICULOS_IV` con `CANTIDAD_CONTRATOS` entero y, si no
  devuelve `MENSAJE_ERROR`, `GRILLA_DESCUENTOS_2` se recarga con `PROC_GET_CONTRATOS_ARTICULOS_IV`
  y los totales con `PROC_GET_TOTALES_IV`, igual que hoy

### Requirement: Validación previa al agregar artículo adicional
Al hacer click en `ARTICULOS_ADICIONALES` ("Agregar artículo"), el sistema SHALL verificar antes de
abrir el browser `PROC_GET_DET_LISTA_PRECIO` que: `CANTIDAD_CONTRATOS` sea un entero mayor a 0,
`LISTA_PRECIOS_ADICIONAL` tenga un valor seleccionado y `GRILLA_DESCUENTOS_2` tenga al menos una
fila. Si alguna condición falla, el sistema SHALL mostrar un `BSAlert()` con el motivo y MUST NOT
abrir el browser ni invocar `PROC_INS_ARTICULOS_ADICIONAL_IV`.

#### Scenario: Sin lista de precios seleccionada
- **WHEN** `LISTA_PRECIOS_ADICIONAL` está vacío y el usuario hace click en `ARTICULOS_ADICIONALES`
- **THEN** se muestra un `BSAlert()` pidiendo seleccionar la lista de precios y no se abre el browser

#### Scenario: Grilla de productos vacía
- **WHEN** `GRILLA_DESCUENTOS_2` no tiene filas y el usuario hace click en `ARTICULOS_ADICIONALES`
- **THEN** se muestra un `BSAlert()` indicando que primero debe agregar un producto y no se abre el browser

#### Scenario: Cantidad inválida
- **WHEN** `CANTIDAD_CONTRATOS` está vacío o no es un entero mayor a 0 y el usuario hace click en `ARTICULOS_ADICIONALES`
- **THEN** se muestra el `BSAlert()` de cantidad obligatoria y numérica y no se abre el browser

### Requirement: Protección contra doble click en la carga de productos
Mientras está en curso la cadena de llamadas disparada por `BTN_ASIGNAR`
(`PROC_INS_CONTRATOS_ARTICULOS_IV` → `PROC_GET_CONTRATOS_ARTICULOS_IV` → `PROC_GET_TOTALES_IV`) o por
`ARTICULOS_ADICIONALES` (`PROC_INS_ARTICULOS_ADICIONAL_IV` → `PROC_GET_CONTRATOS_ARTICULOS_IV` →
`PROC_GET_TOTALES_IV`), el botón que la disparó SHALL permanecer deshabilitado, de modo que clicks
adicionales no generen nuevas inserciones. El botón SHALL volver a habilitarse al terminar la cadena,
tanto si termina bien como si alguna llamada devuelve `MENSAJE_ERROR` o falla.

#### Scenario: Clicks repetidos rápidos en Agregar producto
- **WHEN** el usuario, con datos válidos, hace varios clicks seguidos en `BTN_ASIGNAR` antes de que termine la primera llamada
- **THEN** `PROC_INS_CONTRATOS_ARTICULOS_IV` se invoca una sola vez y `GRILLA_DESCUENTOS_2` muestra
  el producto una sola vez

#### Scenario: El SP devuelve un error de negocio
- **WHEN** `PROC_INS_CONTRATOS_ARTICULOS_IV` devuelve `MENSAJE_ERROR` (ej. "Falta ingresar un plan de venta")
- **THEN** se muestra el mensaje con `BSAlert()` y `BTN_ASIGNAR` vuelve a quedar habilitado

#### Scenario: Falla la llamada al webservice
- **WHEN** cualquiera de las llamadas de la cadena ejecuta su callback de error
- **THEN** el botón que disparó la cadena vuelve a quedar habilitado

#### Scenario: Selección cancelada en el browser de artículos
- **WHEN** el usuario hace click en `ARTICULOS_ADICIONALES`, se abre `PROC_GET_DET_LISTA_PRECIO` y
  lo cierra sin seleccionar un artículo
- **THEN** `ARTICULOS_ADICIONALES` queda habilitado (no queda bloqueado indefinidamente)

### Requirement: Medio de cobro obligatorio al guardar contrato validado
Al hacer click en `BTN_GUARDAR_CONTRATO_VAL` ("Guardar contrato validado"), si `COD_MEDIO_COBRO` está
vacío y `FRAME_MODCOBRO_MODALIDAD` no tiene una modalidad seleccionada, el sistema SHALL mostrar un
`BSAlert()` indicando que debe registrar el medio de cobro, MUST NOT invocar `guardarContrato()` /
`PROC_GUARDAR_CONTRATO_IV` y MUST NOT recargar ni limpiar el formulario (los datos cargados en el ABM
permanecen). Si hay modalidad seleccionada o `COD_MEDIO_COBRO` tiene valor, el sistema SHALL mantener
el flujo de guardado actual. `BTN_GUARDAR_CONTRATO_PRE` no aplica esta validación.

#### Scenario: Guardar validado sin medio de cobro
- **WHEN** `COD_MEDIO_COBRO` está vacío, `FRAME_MODCOBRO_MODALIDAD` no tiene modalidad y el usuario
  hace click en `BTN_GUARDAR_CONTRATO_VAL`
- **THEN** se muestra un `BSAlert()` pidiendo registrar el medio de cobro, no se invoca
  `PROC_GUARDAR_CONTRATO_IV`, la página no se recarga y los controles del ABM (ej. `COD_CONTRATO`,
  `GRILLA_DESCUENTOS_2`, `OBSERVACIONES`) conservan sus valores

#### Scenario: Guardar validado con modalidad cargada en el frame
- **WHEN** `FRAME_MODCOBRO_MODALIDAD` tiene una modalidad seleccionada y el usuario hace click en
  `BTN_GUARDAR_CONTRATO_VAL`
- **THEN** se ejecuta `FRAME_MODCOBRO_guardarMedioCobro()` como hoy y, al continuar, `guardarContrato(1)`

#### Scenario: Guardar validado con medio de cobro ya registrado
- **WHEN** `COD_MEDIO_COBRO` tiene valor (p.ej. contrato buscado con `BTN_BUSCAR_CONTRATO` que ya tenía
  medio de cobro) y el usuario hace click en `BTN_GUARDAR_CONTRATO_VAL`
- **THEN** se invoca `PROC_GUARDAR_CONTRATO_IV` con `GUARDAR_CONTRATO_VALIDADO = 1` como hoy

#### Scenario: Guardar pre ingresado sin medio de cobro
- **WHEN** `COD_MEDIO_COBRO` está vacío, no hay modalidad y el usuario hace click en `BTN_GUARDAR_CONTRATO_PRE`
- **THEN** se invoca `PROC_GUARDAR_CONTRATO_IV` con `GUARDAR_CONTRATO_VALIDADO = 0`, igual que hoy

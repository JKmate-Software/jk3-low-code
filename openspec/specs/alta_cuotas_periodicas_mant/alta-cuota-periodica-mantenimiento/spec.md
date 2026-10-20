# alta-cuota-periodica-mantenimiento Specification

## Purpose

Define el alta de una cuota periódica de mantenimiento desde el formulario web: la secuencia con la
que el operador carga cliente, propuesta, plantilla, categoría, vendedor y medio de cobro, qué datos
son de entrada y cuáles informativos, y qué queda persistido en la base cuando confirma.

## Requirements

### Requirement: Secuencia de carga del alta

El formulario SHALL permitir completar el alta siguiendo la secuencia cliente → propuesta →
plantilla → categoría → vendedor → medio de cobro, habilitando el botón `BTN_GENERAR` solo cuando
estén presentes los datos mínimos para persistir.

#### Scenario: Alta completa con propuesta

- **WHEN** el operador selecciona una propuesta, elige una plantilla en el combo `PLANTILLA`, deja o
  cambia la categoría en el combo `COD_CAT_CUOTA_PERIODICA`, deja o cambia `FECHA_INICIO`, y
  selecciona un medio de cobro en el frame `FMEDIO_COBRO_CLIENTE`
- **THEN** al presionar `BTN_GENERAR` el evento `BTN_GENERAR_CLICK` invoca el webservice
  `PROC_INSERT_CONFIG_MANT` y, ante respuesta exitosa, muestra el mensaje de confirmación y recarga
  el formulario

#### Scenario: Falta la fecha de inicio

- **WHEN** el operador presiona `BTN_GENERAR` con `FECHA_INICIO` vacío
- **THEN** `BTN_GENERAR_CLICK` muestra `BSAlert("Es necesario ingresar una fecha de inicio")` y no
  invoca `PROC_INSERT_CONFIG_MANT`

#### Scenario: Falta el medio de cobro

- **WHEN** el operador presiona `BTN_GENERAR` sin valor en `COD_MEDIO_COBRO` ni en
  `FRAME_MODCOBRO_COD_MEDIO_COBRO`
- **THEN** `BTN_GENERAR_CLICK` muestra `BSAlert("Es necesario seleccionar o crear un medio de
  cobro.")` y no invoca `PROC_INSERT_CONFIG_MANT`

### Requirement: Organización visual del alta

El formulario SHALL presentarse en siete paneles, en este orden: búsqueda (buscador de propuesta y
buscador de cliente, uno al lado del otro), datos de la propuesta, datos del cliente, antecedentes
(`GRILLA_CUOTAS`), ingreso del operador, medio de cobro, y confirmación. Los paneles de datos de la
propuesta y de datos del cliente SHALL ser de solo lectura: se completan con lo que devuelven las
búsquedas, no con lo que escribe el operador.

#### Scenario: Orden de los paneles

- **WHEN** el formulario termina de cargar
- **THEN** los paneles se muestran en ese orden, el panel de ingreso contiene `PLANTILLA`,
  `COD_CAT_CUOTA_PERIODICA`, `DESCRIPCION_CUOTA`, `FECHA_INICIO`, `FECHA_PRIMER_CUOTA`,
  `COD_VENDEDOR` e `IMPORTE`, y
  el panel de confirmación contiene `BTN_GENERAR`

#### Scenario: Paneles de datos no editables

- **WHEN** el operador intenta escribir en cualquier control de los paneles de datos de la propuesta
  o de datos del cliente
- **THEN** el control no acepta la edición

### Requirement: Fecha de inicio y fecha de primera cuota

El formulario SHALL exponer dos fechas con roles distintos:

- `FECHA_INICIO`, **editable**, precargada con la fecha del día. Es la que se envía a
  `PROC_INSERT_CONFIG_MANT` y la que queda en `CONFIG_CUOTAS_PERIODICAS.FECHA_INICIO`. También es la
  que alimenta el cálculo de `IMPORTE` con `PROC_GET_IMPORTE_X_CAT_CUO` y la que valida
  `BTN_GENERAR_CLICK`.
- `FECHA_PRIMER_CUOTA`, **informativa y de solo lectura**, que SHALL mostrar el primer día del mes
  que `PROC_INSERT_CONFIG_MANT` va a grabar como `CUOTAS_PERIODICAS.FECHA_CUOTA`, según la variante
  de la instalación (ver `variantes-por-instalacion`, *Mes de la primera cuota*), y SHALL
  recalcularse cada vez que el operador cambia `FECHA_INICIO`. Lo mostrado y lo grabado SHALL
  coincidir siempre.

#### Scenario: Valores iniciales

- **WHEN** el formulario termina de cargar
- **THEN** `FECHA_INICIO` muestra la fecha del día y admite edición, y `FECHA_PRIMER_CUOTA` muestra
  el primer día del mes que corresponda y no admite edición

#### Scenario: El operador cambia la fecha de inicio

- **WHEN** el operador reemplaza el valor precargado de `FECHA_INICIO` por otra fecha
- **THEN** el alta usa esa fecha, el `IMPORTE` se recalcula con ella, y `FECHA_PRIMER_CUOTA` se
  vuelve a calcular a partir de la fecha nueva

### Requirement: Cliente efectivo

El formulario SHALL resolver un único **cliente efectivo** como el cliente ingresado por el operador
si existe, y en su defecto el primer titular de la propuesta seleccionada. Ese cliente efectivo
SHALL ser el que se envía como `COD_CLIENTE` a `PROC_INSERT_CONFIG_MANT`, el que se muestra en el
control `CLIENTE` y el que recibe `FRAME_MODCOBRO_AsignarCliente`.

#### Scenario: Cliente ingresado distinto del titular de la propuesta

- **WHEN** el operador selecciona un cliente en el browser de clientes y luego una propuesta cuyo
  primer titular es una persona distinta
- **THEN** el hidden `COD_CLIENTE` conserva el cliente ingresado, `FRAME_MODCOBRO_AsignarCliente`
  recibe ese mismo cliente ingresado, y el callback `FRAME_BUSCADOR_PROP_Callback` NO sobrescribe
  `COD_CLIENTE` con el `COD_CLIENTE` devuelto por `PROC_GET_CONTRATO_X_PROPUESTA`

#### Scenario: Sin cliente ingresado

- **WHEN** el operador selecciona una propuesta sin haber ingresado un cliente
- **THEN** el hidden `COD_CLIENTE` toma el `COD_CLIENTE` devuelto por
  `PROC_GET_CONTRATO_X_PROPUESTA` y `FRAME_MODCOBRO_AsignarCliente` recibe ese mismo valor

### Requirement: Selección de categoría con precarga desde plantilla

El formulario SHALL exponer un combo `COD_CAT_CUOTA_PERIODICA` alimentado por el webservice
`PROC_GET_CAT_CUOTAS_PERIODICAS`, precargado con la categoría de la plantilla elegida y modificable
por el operador. El valor vigente del combo SHALL determinar el importe mostrado y SHALL enviarse a
`PROC_INSERT_CONFIG_MANT`.

#### Scenario: La plantilla precarga la categoría

- **WHEN** el operador elige una plantilla en el combo `PLANTILLA`
- **THEN** el evento `PLANTILLA_ONSELECTITEM` consulta `ws_plantilla_cuota_per_x_cod`, posiciona el
  combo `COD_CAT_CUOTA_PERIODICA` en el `COD_CAT_CUOTA_PERIODICA` de esa plantilla y calcula
  `IMPORTE` con `PROC_GET_IMPORTE_X_CAT_CUO` para esa categoría y `FECHA_INICIO`

#### Scenario: El operador cambia la categoría

- **WHEN** el operador selecciona en `COD_CAT_CUOTA_PERIODICA` una categoría distinta de la que trajo
  la plantilla
- **THEN** el evento del combo recalcula `IMPORTE` con `PROC_GET_IMPORTE_X_CAT_CUO` usando la
  categoría recién elegida, y `BTN_GENERAR_CLICK` envía esa categoría a `PROC_INSERT_CONFIG_MANT`

#### Scenario: Categoría sin plantilla asociada

- **WHEN** el operador elige en `COD_CAT_CUOTA_PERIODICA` una categoría que no es la de ninguna
  plantilla de `PLANTILLAS_CUOTAS_PERIODICAS` (por ejemplo `GRAMA CRUZ NORMAL`)
- **THEN** el alta se completa igual y `CONFIG_CUOTAS_PERIODICAS.COD_CAT_CUOTA_PERIODICA` queda con
  esa categoría

### Requirement: Contrato de retorno del alta

`PROC_INSERT_CONFIG_MANT` SHALL devolver `RESULTADO SMALLINT` (1 éxito / 0 error) y
`MENSAJE_ERROR VARCHAR(500)` junto con `COD_CONFIGURACION`, según la convención de stored
procedures invocados directamente por la aplicación. Todas las validaciones SHALL ejecutarse antes
de la primera escritura, de modo que un rechazo (`RESULTADO = 0`) no deje ninguna fila escrita en
las tablas del alta y `COD_CONFIGURACION` quede NULL. `BTN_GENERAR_CLICK` SHALL mostrar
`MENSAJE_ERROR` al operador y no continuar con el flujo de éxito.

#### Scenario: Alta rechazada por una validación

- **WHEN** `BTN_GENERAR_CLICK` invoca `PROC_INSERT_CONFIG_MANT` con datos que no pasan una
  validación del SP
- **THEN** la respuesta trae `RESULTADO` en `0` y `MENSAJE_ERROR` con el motivo, el evento muestra
  ese texto al operador, no recarga el formulario, y no queda ninguna fila en
  `CONFIG_CUOTAS_PERIODICAS`, `CUOTAS_PERIODICAS_SERVICIOS`, `CUOTAS_PERIODICAS`,
  `CONFIG_CUOTAS_PER_FECHAIMPORTE` ni `MENSAJES_CLIENTES`

#### Scenario: Alta exitosa

- **WHEN** `BTN_GENERAR_CLICK` invoca `PROC_INSERT_CONFIG_MANT` con datos válidos
- **THEN** la respuesta trae `RESULTADO` en `1`, `MENSAJE_ERROR` vacío y `COD_CONFIGURACION` con el
  código generado

### Requirement: Validaciones del alta

`PROC_INSERT_CONFIG_MANT` SHALL validar sus datos antes de escribir nada, devolviendo
`RESULTADO = 0` con un `MENSAJE_ERROR` legible en lugar de propagar un error de base. Las
validaciones SHALL cubrir: cliente, usuario, fecha de inicio y plantilla presentes y existentes;
sucursal, propuesta, vendedor y medio de cobro existentes cuando vienen informados; categoría
efectiva resuelta y existente; y la posibilidad de crear el medio de cobro cuando no se informa
uno.

#### Scenario: Medio de cobro de otro cliente

- **WHEN** se invoca el SP con un `COD_MEDIO_COBRO` cuyo `MEDIOS_COBROS.COD_CLIENTE` es distinto
  del `COD_CLIENTE` recibido
- **THEN** el alta se rechaza con `RESULTADO = 0` y un `MENSAJE_ERROR` que indica que el medio de
  cobro pertenece a otro cliente

#### Scenario: Sin medio de cobro y sin zona de cobranza válida

- **WHEN** se invoca el SP con `COD_MEDIO_COBRO` NULL y la categoría efectiva no tiene una
  `COD_ZONA_COBRANZA_X_DEFECTO` que exista en `ZONA_COBRANZA`
- **THEN** el alta se rechaza con `RESULTADO = 0` en lugar de crear un medio de cobro contra una
  zona inexistente

#### Scenario: Categoría marcada con cotitulares

- **WHEN** el operador confirma el alta con una categoría cuya `CON_COTITULARES` es `1`
- **THEN** el alta se rechaza con `RESULTADO = 0` y un `MENSAJE_ERROR` que lo explica, porque ni el
  formulario ni el SP registran `CONFIG_CUOTA_PER_CLIENTES`

#### Scenario: Categoría sin servicios vigentes

- **WHEN** la categoría efectiva no tiene ninguna fila de `CAT_CUOTAS_SERVICIOS` vigente a la fecha
  de inicio
- **THEN** el alta se rechaza con `RESULTADO = 0`, en lugar de generar una configuración con
  importe 0

#### Scenario: Propuesta con la misma categoría ya configurada

- **WHEN** se confirma un alta con propuesta y ya existe una fila en `CONFIG_CUOTAS_PERIODICAS`
  para esa misma propuesta y esa misma categoría
- **THEN** el alta se rechaza con `RESULTADO = 0`

#### Scenario: Error de base no previsto

- **WHEN** una de las escrituras del alta falla por un error de base que el SP no valida
- **THEN** el SP no lo convierte en `RESULTADO = 0`: la excepción propaga y la transacción de la
  llamada deshace lo escrito

### Requirement: Importe informativo

El control `IMPORTE` SHALL ser de solo lectura. Su valor lo determina la categoría vigente vía
`PROC_GET_IMPORTE_X_CAT_CUO` y el operador no SHALL poder modificarlo.

#### Scenario: El operador intenta editar el importe

- **WHEN** el formulario está cargado y el operador intenta escribir en `IMPORTE`
- **THEN** el control no acepta la edición y conserva el valor calculado a partir de
  `COD_CAT_CUOTA_PERIODICA`

### Requirement: Descripción como dato de entrada

El valor que el operador deja en `DESCRIPCION_CUOTA` SHALL persistirse sin alteración en
`CONFIG_CUOTAS_PERIODICAS.DESCRIPCION`. El formulario SHALL impedir el ingreso de más de 50
caracteres, que es el largo de la columna destino.

#### Scenario: El operador edita la descripción precargada

- **WHEN** el operador reemplaza el texto que `PLANTILLA_ONSELECTITEM` precargó en
  `DESCRIPCION_CUOTA` y confirma con `BTN_GENERAR`
- **THEN** `CONFIG_CUOTAS_PERIODICAS.DESCRIPCION` queda con el texto que escribió el operador, y no
  con `'SOL.' || <nombre del cliente>`

#### Scenario: Descripción en el límite de longitud

- **WHEN** el operador intenta escribir más de 50 caracteres en `DESCRIPCION_CUOTA`
- **THEN** el control no admite caracteres adicionales y el alta no falla con error de truncamiento
  de Firebird

### Requirement: Medio de cobro del cliente efectivo

El medio de cobro ofrecido y persistido SHALL corresponder siempre al cliente efectivo. Cuando ese
cliente tiene medio de cobro por defecto, el formulario SHALL precargarlo.

#### Scenario: Precarga del medio de cobro por defecto

- **WHEN** se resuelve el cliente efectivo a partir de una propuesta y
  `PROC_GET_CONTRATO_X_PROPUESTA` devuelve `COD_MEDIO_COBRO_CLIENTE` no nulo
- **THEN** el hidden `COD_MEDIO_COBRO` queda con ese valor en lugar de vaciarse

#### Scenario: Alta de un medio de cobro nuevo

- **WHEN** el operador da de alta un medio de cobro en el frame `FMEDIO_COBRO_CLIENTE`
- **THEN** `FRAME_MODCOBRO_continuarGuardarMedioCobro` deja el código resultante en
  `COD_MEDIO_COBRO` y ese medio queda asociado al cliente efectivo, no al titular de la propuesta

### Requirement: Persistencia del alta

Al confirmar, `PROC_INSERT_CONFIG_MANT` SHALL registrar en una sola operación la configuración, sus
servicios, la primera cuota, el historial de precios y el mensaje al cliente.

#### Scenario: Registros generados por un alta exitosa

- **WHEN** `BTN_GENERAR_CLICK` invoca `PROC_INSERT_CONFIG_MANT` con datos válidos
- **THEN** se inserta una fila en `CONFIG_CUOTAS_PERIODICAS`, una fila por cada servicio vigente de
  la categoría en `CUOTAS_PERIODICAS_SERVICIOS` (tomados de `CAT_CUOTAS_SERVICIOS`), la primera cuota
  en `CUOTAS_PERIODICAS`, una fila en `CONFIG_CUOTAS_PER_FECHAIMPORTE` y un aviso en
  `MENSAJES_CLIENTES`

#### Scenario: Historial de precios de la primera cuota

- **WHEN** se genera el alta con fecha de inicio `FECHA_INICIO` e importe resultante de la categoría
- **THEN** `CONFIG_CUOTAS_PER_FECHAIMPORTE` recibe una fila con ese `COD_CONFIGURACION`,
  `FECHA_DESDE` igual a la fecha de inicio y el importe correspondiente

### Requirement: La primera cuota cubre un mes completo

La primera cuota generada SHALL abarcar un mes calendario completo: `FECHA_CUOTA` en el primer día
de ese mes, y `FECHA_HASTA` y `FECHA_VENCIMIENTO` en el último día del mismo mes. Cuál es ese mes
depende de la instalación — ver `variantes-por-instalacion`, *Mes de la primera cuota*.

#### Scenario: Vencimiento calculado

- **WHEN** se genera el alta con `FECHA_INICIO` en cualquier día del mes
- **THEN** la fila de `CUOTAS_PERIODICAS` queda con `FECHA_CUOTA` en el primer día del mes que
  corresponda, y `FECHA_HASTA` y `FECHA_VENCIMIENTO` en el último día de ese mismo mes

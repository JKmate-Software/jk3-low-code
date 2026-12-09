# asignacion-proveedor-articulos Specification

## Purpose

Permite asignar el proveedor/convenio a uno o varios artículos de un servicio de sepelio en el
formulario `reasignar_articulos` y generar desde ahí una orden de compra por cada proveedor.

## Requirements

### Requirement: Grilla de artículos con selección múltiple
La grilla `GRIDFORMS` SHALL permitir seleccionar varias filas a la vez (`MULTISELECCION = 1`).

#### Scenario: Selección de varias filas
- **WHEN** el usuario marca tres artículos en `GRIDFORMS`
- **THEN** las tres filas quedan seleccionadas al mismo tiempo

### Requirement: Asignar Proveedor exige al menos una fila seleccionada
Si no hay filas seleccionadas en `GRIDFORMS`, el botón **Asignar Proveedor** (`CONTROL_FORM_100381503`)
SHALL avisar "Seleccione al menos una fila" y no abrir el browser.

#### Scenario: Sin selección
- **WHEN** el usuario presiona Asignar Proveedor sin filas seleccionadas
- **THEN** se muestra el aviso "Seleccione al menos una fila" y no se abre `Get_Convenio_Articulo`

### Requirement: Asignación secuencial por fila seleccionada
Por cada fila seleccionada sin orden generada (`COD_COMPROBANTE_PROVEEDOR` nulo), **Asignar Proveedor**
SHALL abrir el browser `Get_Convenio_Articulo` con el `COD_ARTICULO` de esa fila, una fila después
de la otra, en el orden de la grilla. Al elegir un registro, la fila SHALL quedar con `CONVENIO`,
`PROVEEDOR`, `COD_CONVENIO_PRESTADOR`, `COD_PROVEEDOR` y `PRECIO_COSTO` del registro elegido. El
browser abre el siguiente artículo recién cuando se resolvió el anterior.

#### Scenario: Convenio único se autoselecciona
- **WHEN** para el artículo de una fila `Get_Convenio_Articulo` devuelve un único registro
- **THEN** el browser lo selecciona sin intervención, la fila queda asignada con ese convenio y se pasa a la fila siguiente

#### Scenario: Varios convenios
- **WHEN** para el artículo de una fila `Get_Convenio_Articulo` devuelve más de un registro
- **THEN** el browser pide al usuario elegir uno, la fila queda asignada con el elegido y se pasa a la fila siguiente

#### Scenario: Proveedores distintos por artículo
- **WHEN** se seleccionan dos artículos y en cada uno se elige un convenio de un proveedor distinto
- **THEN** cada fila queda con su propio `COD_PROVEEDOR` y `PRECIO_COSTO`

### Requirement: Filas con orden generada se saltean
Las filas seleccionadas con `COD_COMPROBANTE_PROVEEDOR` no nulo SHALL saltearse, sin abrir el browser
para ellas, y SHALL aparecer en el resumen final como salteadas por tener orden.

#### Scenario: Selección mixta
- **WHEN** se seleccionan tres filas y una ya tiene `NRO_ORDEN`
- **THEN** el browser se abre solo para las otras dos y el resumen lista la tercera como salteada por tener orden

#### Scenario: Todas las seleccionadas tienen orden
- **WHEN** todas las filas seleccionadas tienen `COD_COMPROBANTE_PROVEEDOR` no nulo
- **THEN** no se abre el browser y se informa que las filas seleccionadas ya tienen comprobante

### Requirement: Cancelar el browser saltea solo esa fila
Si el usuario cancela `Get_Convenio_Articulo` en una fila, esa fila SHALL quedar sin cambios y el
proceso SHALL continuar con la siguiente fila seleccionada.

#### Scenario: Cancelación en una fila intermedia
- **WHEN** de tres filas seleccionadas el usuario cancela el browser en la segunda
- **THEN** la primera y la tercera quedan asignadas, la segunda queda sin cambios y el resumen la lista como cancelada

### Requirement: Artículo sin convenios no corta el recorrido
Si `Get_Convenio_Articulo` no devuelve registros para el artículo de una fila, esa fila SHALL
quedar sin cambios, el proceso SHALL continuar con la siguiente fila seleccionada y el artículo
SHALL aparecer en el resumen como sin convenios con proveedores.

#### Scenario: Artículo sin convenios en una selección múltiple
- **WHEN** de tres filas seleccionadas el artículo de la segunda no tiene convenios
- **THEN** se asignan la primera y la tercera, la segunda queda sin cambios y el resumen la lista como sin convenios con proveedores

### Requirement: Resumen al terminar la asignación múltiple
Al procesar todas las filas seleccionadas, el formulario SHALL mostrar un único aviso con la cantidad
de filas asignadas y los artículos salteados por tener orden, por cancelación y por no tener convenios (solo las categorías
que tengan elementos).

#### Scenario: Resumen
- **WHEN** termina el recorrido con 2 filas asignadas y 1 cancelada
- **THEN** se muestra un aviso con "2 asignadas" y el artículo cancelado identificado por código y descripción

### Requirement: Propagación del proveedor solo con una fila seleccionada
Cuando se seleccionó exactamente una fila y se le asignó convenio, el formulario SHALL preguntar
"Desea añadir el mismo proveedor a los demás artículos?". Si se acepta, a cada fila sin orden y sin
convenio se le SHALL buscar el precio con `Get_Datos_ArticuloxConvenio` (artículo + convenio
elegido). Las filas para las que el webservice no devuelve datos SHALL quedar sin cambios y
SHALL informarse. Con más de una fila seleccionada, el confirm NO SHALL mostrarse.

#### Scenario: Una fila, propagación aceptada
- **WHEN** se asigna una sola fila y el usuario acepta el confirm
- **THEN** las filas sin orden y sin convenio cuyo artículo está en el convenio quedan asignadas con ese proveedor

#### Scenario: Artículo fuera del convenio
- **WHEN** en la propagación `Get_Datos_ArticuloxConvenio` no devuelve filas para un artículo
- **THEN** esa fila queda sin cambios, no se produce error y el artículo se informa como no asignado

#### Scenario: Varias filas, sin confirm
- **WHEN** se seleccionan dos o más filas y se asignan
- **THEN** no aparece el confirm de propagación

### Requirement: Guardar valida comprobante y talonario antes de grabar
Si `ddlTipCom` o `ddlTal` están vacíos, **Guardar Cambios** (`CONTROL_FORM_100381505`) SHALL avisar
"Seleccione un Tipo de Comprobante y Talonario" sin ejecutar `Actualizar_Convenio_Art_sep` ni
`Insertar_Orden_Serv_Sep`.

#### Scenario: Falta talonario
- **WHEN** hay filas con convenio asignado y el usuario presiona Guardar Cambios sin elegir `ddlTal`
- **THEN** se muestra el aviso y no se graba ningún convenio en `SERVICIO_SEPELIO_ARTICULOS`

### Requirement: Guardar informa todas las órdenes generadas
Después de ejecutar `Insertar_Orden_Serv_Sep` (`PROC_GENE_ORDENES_SERV_SEP_JK3`, que genera una
orden por cada proveedor distinto entre los artículos pendientes), el formulario SHALL informar
todos los `NRO_COMPROBANTE` devueltos y recargar la grilla.

#### Scenario: Dos proveedores
- **WHEN** los artículos pendientes tienen asignados dos proveedores distintos y se presiona Guardar Cambios
- **THEN** se generan dos órdenes de compra y el aviso lista los dos números de comprobante

#### Scenario: Un proveedor
- **WHEN** todos los artículos pendientes tienen el mismo proveedor
- **THEN** se genera una sola orden con todos esos artículos y el aviso muestra ese número

### Requirement: Orden generada con el usuario que operó
Cada orden de compra que genera **Guardar Cambios** (`CONTROL_FORM_100381505`) vía
`Insertar_Orden_Serv_Sep` (`PROC_GENE_ORDENES_SERV_SEP_JK3`) SHALL quedar grabada en
`COMPROBANTES_PROVEEDORES.COD_USUARIO` con el usuario logueado que presionó el botón, el mismo que
queda en `CIRCUITO_PROCESO_HISTORIAL.COD_USUARIO` del proceso inicial del circuito. El SP NO SHALL
grabar un usuario fijo.

#### Scenario: Usuario no admin genera una orden
- **WHEN** un usuario con `COD_USUARIO = 1040` presiona Guardar Cambios y se genera una orden
- **THEN** el registro de `COMPROBANTES_PROVEEDORES` de esa orden queda con `COD_USUARIO = 1040` y no con `0` (`admin`)

#### Scenario: Varias órdenes en un mismo guardado
- **WHEN** el guardado genera dos órdenes porque hay dos proveedores distintos
- **THEN** las dos órdenes quedan con el `COD_USUARIO` del usuario que operó

#### Scenario: Cabecera e historial coinciden
- **WHEN** se genera una orden desde el formulario
- **THEN** `COMPROBANTES_PROVEEDORES.COD_USUARIO` es igual al `COD_USUARIO` del primer registro de `CIRCUITO_PROCESO_HISTORIAL` de ese `COD_COMPROBANTE_PROVEEDOR`

### Requirement: Orden generada respeta la autorización automática de la estación
Cuando **Guardar Cambios** (`CONTROL_FORM_100381505`) genera órdenes vía `Insertar_Orden_Serv_Sep`
(`PROC_GENE_ORDENES_SERV_SEP_JK3`), si en `ESTACIONES_PROCESO_EJECUTA` la estación del usuario que operó
(`COD_USUARIO`) para el proceso inicial del circuito elegido (`CIRCUITOS_MODELOS.COD_PROCESO_INICIAL`) y
la sucursal del servicio (`SERVICIO_SEPELIO.COD_SUCURSAL`) tiene `AUTORIZA_AUTOMATICO = 1`, cada renglón
de la orden en `DET_COMPROBANTES_PROVEEDORES` SHALL quedar con `COD_USUARIO_AUTORIZO` igual a ese
usuario y `FECHA_HORA_AUTORIZO` con la fecha y hora de la generación. Si además el paso siguiente al
proceso inicial en `DET_CIRCUITOS_MODELOS` es un proceso con `PROCESOS.ES_PROCESO_AUTORIZACION = 1`, ese
paso SHALL registrarse en `CIRCUITO_PROCESO_HISTORIAL` para la orden, con el mismo usuario. Sin esa marca
(estación inexistente o `AUTORIZA_AUTOMATICO = 0`), los renglones SHALL quedar con
`COD_USUARIO_AUTORIZO` y `FECHA_HORA_AUTORIZO` nulos y el historial solo con el proceso inicial.

#### Scenario: Circuito sin paso de autorización, usuario con autorización automática
- **WHEN** un usuario con `AUTORIZA_AUTOMATICO = 1` en el proceso 63 y la sucursal del servicio genera una orden eligiendo el circuito 27 (63 → 32)
- **THEN** todos los renglones de la orden quedan con `COD_USUARIO_AUTORIZO` = ese usuario y `FECHA_HORA_AUTORIZO` no nula, el historial tiene solo el paso 63, y `PROC_DET_REM_CIRCUITOS_COMPRAS` la carga en la remisión (proceso 32)

#### Scenario: Circuito con paso de autorización, usuario con autorización automática
- **WHEN** un usuario con `AUTORIZA_AUTOMATICO = 1` en el proceso 30 y la sucursal del servicio genera una orden eligiendo el circuito 37 (30 → 31 → 32)
- **THEN** los renglones quedan autorizados por ese usuario y `CIRCUITO_PROCESO_HISTORIAL` de la orden tiene los pasos 30 y 31, ambos con ese `COD_USUARIO`

#### Scenario: Usuario sin autorización automática
- **WHEN** el usuario que genera la orden no tiene estación en el proceso inicial y la sucursal, o la tiene con `AUTORIZA_AUTOMATICO = 0`
- **THEN** los renglones quedan con `COD_USUARIO_AUTORIZO` y `FECHA_HORA_AUTORIZO` nulos y el historial solo tiene el proceso inicial, como antes del cambio

#### Scenario: Varias órdenes en un mismo guardado
- **WHEN** el guardado genera dos órdenes por haber dos proveedores y el usuario tiene `AUTORIZA_AUTOMATICO = 1`
- **THEN** las dos órdenes quedan con todos sus renglones autorizados por ese usuario

### Requirement: Neto de la orden generada según la cantidad
`PROC_GENE_ORDENES_SERV_SEP_JK3` SHALL grabar en cada renglón de `DET_COMPROBANTES_PROVEEDORES`
`IMPORTE = SERVICIO_SEPELIO_ARTICULOS.PRECIO_COSTO` (precio unitario) y
`NETO = PRECIO_COSTO × CANTIDAD` redondeado a 2 decimales, y en `COMPROBANTES_PROVEEDORES.NETO` SHALL
grabar la suma de los `NETO` de los renglones de esa orden. El campo de salida `TOTAL` SHALL devolver ese
mismo neto de cabecera.

#### Scenario: Renglón con cantidad mayor a 1
- **WHEN** se genera la orden de un proveedor con un único artículo de `CANTIDAD = 5` y `PRECIO_COSTO = 248000`
- **THEN** el renglón queda con `IMPORTE = 248000` y `NETO = 1240000`, y `COMPROBANTES_PROVEEDORES.NETO = 1240000`

#### Scenario: Varios renglones
- **WHEN** la orden de un proveedor tiene un artículo de 2 × 1000 y otro de 1 × 500
- **THEN** los renglones quedan con `NETO` 2000 y 500, y la cabecera con `NETO = 2500`

#### Scenario: Cantidad 1 no cambia
- **WHEN** todos los artículos de la orden tienen `CANTIDAD = 1`
- **THEN** los netos de renglón y cabecera son iguales a los que se grababan antes del cambio

### Requirement: Validación previa con contrato RESULTADO/MENSAJE_ERROR
`PROC_GENE_ORDENES_SERV_SEP_JK3` SHALL devolver, además de sus campos actuales, `RESULTADO` (1 éxito /
0 error) y `MENSAJE_ERROR`. Antes de grabar cualquier dato SHALL validar, en este orden:
1. que el servicio tenga renglones en `SERVICIO_SEPELIO_ARTICULOS` sin `COD_COMPROBANTE_PROVEEDOR` y con
   proveedor asignado;
2. que `COD_TALONARIO_NUEVO` exista en `TALONARIOS`;
3. que el modelo `COD_CIRCUITO_MODELO` tenga `COD_PROCESO_INICIAL`;
4. que ninguno de esos renglones tenga `PRECIO_COSTO` o `CANTIDAD` nulos.

Ante el primer fallo SHALL devolver una única fila con `RESULTADO = 0` y un `MENSAJE_ERROR` legible para
el usuario, sin insertar ni actualizar nada. En el caso exitoso SHALL devolver una fila por orden generada,
como hoy, con `RESULTADO = 1` y `MENSAJE_ERROR` nulo.

#### Scenario: Sin renglones pendientes
- **WHEN** se llama al SP para un servicio cuyos artículos ya tienen orden o no tienen proveedor
- **THEN** devuelve una fila con `RESULTADO = 0` y un mensaje de que no hay artículos con proveedor pendientes de orden, y no se crea ningún `COMPROBANTES_PROVEEDORES`

#### Scenario: Talonario inexistente
- **WHEN** `COD_TALONARIO_NUEVO` no existe en `TALONARIOS`
- **THEN** devuelve `RESULTADO = 0` con un mensaje de talonario inexistente y no se graba nada

#### Scenario: Circuito sin proceso inicial
- **WHEN** `CIRCUITOS_MODELOS.COD_PROCESO_INICIAL` del modelo elegido es nulo o el modelo no existe
- **THEN** devuelve `RESULTADO = 0` con un mensaje de circuito sin proceso inicial y no se graba nada

#### Scenario: Renglón sin precio
- **WHEN** uno de los renglones pendientes con proveedor tiene `PRECIO_COSTO` nulo
- **THEN** devuelve `RESULTADO = 0` con un mensaje que identifica el artículo y no se genera ninguna orden, tampoco las de otros proveedores

#### Scenario: Generación exitosa
- **WHEN** las validaciones pasan y hay dos proveedores pendientes
- **THEN** devuelve dos filas, cada una con su `NRO_COMPROBANTE`, `RESULTADO = 1` y `MENSAJE_ERROR` nulo

### Requirement: Guardar informa el motivo cuando no se generan órdenes
En `CONTROL_FORM_100381505_CLICK`, si la respuesta de `Insertar_Orden_Serv_Sep` trae una fila con
`RESULTADO = 0`, el formulario SHALL mostrar `MENSAJE_ERROR` con `BSAlert` en lugar de la lista de
comprobantes, y SHALL recargar la grilla igual (los convenios ya se grabaron con
`Actualizar_Convenio_Art_sep`).

#### Scenario: Error de validación
- **WHEN** se presiona Guardar Cambios y el SP devuelve `RESULTADO = 0` por un renglón sin precio
- **THEN** se muestra el mensaje del SP, no aparece "Se generó el nro de comprobante" y la grilla se recarga

#### Scenario: Éxito
- **WHEN** el SP devuelve filas con `RESULTADO = 1`
- **THEN** el aviso lista los `NRO_COMPROBANTE` igual que hoy

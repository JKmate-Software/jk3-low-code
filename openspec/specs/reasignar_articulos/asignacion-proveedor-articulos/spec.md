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

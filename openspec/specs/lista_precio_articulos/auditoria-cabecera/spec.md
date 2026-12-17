# lista_precio_articulos/auditoria-cabecera Specification

## Purpose

Deja registro de quien dio de alta o modifico la cabecera de una lista de precios de articulos y cuando, y permite consultarlo desde el propio formulario de la lista.

## Requirements

### Requirement: Registro de alta de una lista
El sistema SHALL grabar en `AUDITORIA_LISTA_PRECIO_CAB` una fila con accion `ALTA` cuando se da de alta una lista desde `abm/ListaPrecioArticulos`, con el usuario logueado y la fecha y hora del alta.

#### Scenario: Alta de una lista nueva
- **WHEN** el usuario guarda una lista nueva y el evento `onAfterInsertRecord` recibe su clave
- **THEN** se ejecuta `PROC_INS_AUDIT_LISTA_PRECIO_CAB` con `P_ACCION = 'ALTA'`
- **AND** queda una fila con el `COD_USUARIO` logueado y los valores guardados de las columnas auditadas

### Requirement: Registro de modificacion de una lista
El sistema SHALL grabar una fila `MODIFICACION` cuando se modifica una lista desde el formulario y al menos una columna auditada difiere de la ultima fila registrada para esa lista; si ninguna difiere, MUST NOT grabar nada.

#### Scenario: Se cambia una columna auditada
- **WHEN** el usuario cambia, por ejemplo, `FECHA_HASTA` y guarda, y `onAfterUpdateRecord` recibe la clave
- **THEN** `PROC_INS_AUDIT_LISTA_PRECIO_CAB` graba una fila `MODIFICACION` con el usuario y el estado nuevo de la lista

#### Scenario: Se guarda sin cambiar nada auditado
- **WHEN** el usuario guarda la lista sin cambiar ninguna columna auditada
- **THEN** el procedure responde `RESULTADO = 1` sin insertar ninguna fila

### Requirement: Columnas auditadas
El sistema SHALL auditar `NOMBRE` y las columnas de la pestana Configuracion: `FECHA_DESDE`, `FECHA_HASTA`, `COD_CAT_MARGEN_VENTA`, `COD_CAT_DESCUENTO`, `COD_MONEDA`, `COD_EMPRESA`, `FUENTE_MARGEN`, `MARGEN_VENTA`, `INCLUYE_IMPUESTOS`, `TIPO_REDONDEO` y `PRECISION_REDONDEO`.

#### Scenario: Cambio fuera de las columnas auditadas
- **WHEN** se modifica una columna que no esta en esa lista (por ejemplo `PARA_FUNERARIA`)
- **THEN** no se graba ninguna fila de auditoria por ese cambio

### Requirement: Baja fuera de alcance
El sistema MUST NOT registrar en `AUDITORIA_LISTA_PRECIO_CAB` la baja de una lista.

#### Scenario: Se elimina una lista
- **WHEN** el usuario elimina una lista
- **THEN** no se ejecuta `PROC_INS_AUDIT_LISTA_PRECIO_CAB`

### Requirement: Consulta del registro de modificaciones
El sistema SHALL ofrecer en el formulario el boton "Ver registro de modificaciones", habilitado solo con una lista cargada, que abra una ventana con el historial de esa lista, filtrable por rango de fechas, ordenado del mas reciente al mas antiguo, via `PROC_GET_AUDIT_LISTA_PRECIO_CAB`.

#### Scenario: Lista con modificaciones
- **WHEN** el usuario abre una lista con historial y presiona "Ver registro de modificaciones"
- **THEN** la ventana muestra por cada fila fecha y hora, accion, usuario (nombre), los valores de las columnas con las descripciones de categoria, moneda y empresa, y los campos modificados respecto de la fila anterior

#### Scenario: Lista sin historial
- **WHEN** la lista no tiene filas de auditoria
- **THEN** la ventana muestra "Sin registros" sin error

#### Scenario: Lista nueva sin guardar
- **WHEN** el formulario esta en alta y todavia no hay clave
- **THEN** el boton esta deshabilitado

### Requirement: Boton visible solo con permiso de edicion
El sistema SHALL mostrar el boton "Ver registro de modificaciones" solo al usuario cuyo permiso efectivo sobre `abm/ListaPrecioArticulos` (`PERMISOS_EFECTIVOS_PROCESO_W`) tenga `SOLO_LECTURA = 0`, con el mismo criterio que "Ver historial" de Detalle de Precios; el boton MUST permanecer oculto hasta conocer el permiso y cuando no haya permiso configurado.

#### Scenario: Usuario con permiso de edicion
- **WHEN** el permiso efectivo del usuario sobre el proceso tiene `SOLO_LECTURA = 0`
- **THEN** el boton se muestra

#### Scenario: Usuario de solo lectura o sin permiso configurado
- **WHEN** `SOLO_LECTURA = 1` o la consulta no devuelve ninguna fila
- **THEN** el boton queda oculto

### Requirement: Auditoria completada antes de recargar
El sistema SHALL ejecutar la llamada de auditoria de forma sincronica, porque el ABM recarga la pagina justo despues de los eventos `onAfterInsertRecord` y `onAfterUpdateRecord` y cancelaria una llamada asincrona.

#### Scenario: Guardado con recarga de pagina
- **WHEN** el ABM recarga la pagina tras guardar
- **THEN** la fila de auditoria ya quedo grabada

### Requirement: Falla de la auditoria visible
El sistema SHALL avisar con `BSAlert` si la llamada de auditoria falla o responde `RESULTADO` distinto de 1, sin deshacer el guardado de la lista.

#### Scenario: Error al auditar
- **WHEN** `PROC_INS_AUDIT_LISTA_PRECIO_CAB` falla despues de guardar la lista
- **THEN** el usuario ve el mensaje de error y la lista queda guardada

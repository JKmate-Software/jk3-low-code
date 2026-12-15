# notificacion-email-alta-solicitud Specification

## Purpose

Define la plantilla de notificación email que confirma al cliente el alta de una solicitud registrada
desde autogestión (`abm/ingreso_reclamo`), el dataset que alimenta sus marcadores y cómo se configura
de forma portable en cada base.

## Requirements

### Requirement: Dataset de notificación del reclamo
El sistema DEBE exponer, mediante el stored procedure `PROC_GET_DATOS_NOTIF_RECLAMO(P_COD_RECLAMO)` y
el webservice `PROC_GET_DATOS_NOTIF_RECLAMO`, una única fila por reclamo con las columnas
`COD_RECLAMO`, `COD_CLIENTE`, `CLIENTE`, `EMAIL`, `CATEGORIA`, `CATEGORIA_PADRE`, `TIPO_SOLICITUD` y
`FECHA`. `CATEGORIA` es la categoría principal (la categoría hoja de `CAT_MENSAJE` del **primer**
mensaje del reclamo, el de menor `DET_RECLAMOS_CLIENTES.FECHA_ORDEN`) y `CATEGORIA_PADRE` es su
padre directo (`CAT_MENSAJE.COD_CAT_MENSAJE_PADRE`).

#### Scenario: Reclamo con categoría que tiene padre
- **WHEN** se ejecuta `PROC_GET_DATOS_NOTIF_RECLAMO` con un `P_COD_RECLAMO` cuyo primer mensaje en
  `MENSAJES_CLIENTES` tiene una categoría con `COD_CAT_MENSAJE_PADRE` no nulo
- **THEN** devuelve una sola fila con `CATEGORIA` = categoría hoja, `CATEGORIA_PADRE` = categoría
  padre y `TIPO_SOLICITUD` = `'<CATEGORIA_PADRE> - <CATEGORIA>'`

#### Scenario: Reclamo con categoría sin padre
- **WHEN** la categoría del primer mensaje del reclamo no tiene `COD_CAT_MENSAJE_PADRE`
- **THEN** `CATEGORIA_PADRE` es NULL y `TIPO_SOLICITUD` = `CATEGORIA`, nunca vacío

#### Scenario: Reclamo con varios mensajes de seguimiento
- **WHEN** el reclamo tiene varias filas en `DET_RECLAMOS_CLIENTES` (mensajes posteriores con otras
  categorías)
- **THEN** devuelve una sola fila, con la categoría del mensaje de menor `FECHA_ORDEN`

#### Scenario: Reclamo inexistente
- **WHEN** `P_COD_RECLAMO` no existe en `DET_RECLAMOS_CLIENTES`
- **THEN** el procedure devuelve un dataset vacío, sin error

### Requirement: Datos del cliente y fecha en el dataset
El dataset DEBE devolver en `CLIENTE` el `CLIENTES.NOMBRE` recortado o, si está vacío o NULL, la
concatenación de `NOMBRE_SOLO` y `APELLIDO_SOLO`. `EMAIL` DEBE ser `CLIENTES.EMAIL` recortado. `FECHA`
DEBE ser la fecha del primer mensaje del reclamo con formato `dd/mm/aaaa`.

#### Scenario: Cliente con NOMBRE vacío
- **WHEN** el cliente del reclamo tiene `CLIENTES.NOMBRE` vacío y `NOMBRE_SOLO`/`APELLIDO_SOLO`
  cargados
- **THEN** `CLIENTE` devuelve `'<NOMBRE_SOLO> <APELLIDO_SOLO>'`

#### Scenario: Formato de fecha
- **WHEN** el primer mensaje del reclamo tiene `FECHA_ORDEN` = `2026-10-05 17:39:34`
- **THEN** `FECHA` devuelve `'05/10/2026'`

### Requirement: Plantilla email ALTARECLAMOAUTG
El sistema DEBE contar con una fila en `PLANTILLAS_NOTIFICACIONES` con `EVENTO = 'ALTARECLAMOAUTG'`,
`COD_TIPO_NOTIFICACION = 1` (EMAIL), `COD_METODO_WEBSERVICE` del webservice
`PROC_GET_DATOS_NOTIF_RECLAMO`, `CAMPO_DESTINATARIO = 'EMAIL'`, `ACTIVO = 1`, sin reporte
(`COD_REPORTE_WEB` NULL), con `CANT_INTERVALO`, `INTERVALO_CON_EVENT`, `INTERVALO_SIN_EVENT` y
`TIPOINTERVALO_*` cargados, y con una fila en `PARAMS_PLANTILLAS_NOTIF` (`ORDEN = 1`,
`NOMBRE = 'P_COD_RECLAMO'`, `TIPO_DATO = 'Entero'`). El `ASUNTO` y el cuerpo HTML (`PLANTILLA`) DEBEN
usar solo marcadores que existen como columnas del dataset (`[CLIENTE]`, `[FECHA]`,
`[TIPO_SOLICITUD]`, `[COD_RECLAMO]`). El cuerpo DEBE abrir con el título "Inicio de solicitud",
confirmar que la solicitud quedó registrada (fecha, tipo y número) e incluir textualmente: "Nuestro
equipo revisará tu caso y adelantará las gestiones necesarias para brindarte una respuesta
oportuna." y "Tus manifestaciones son importantes para fortalecer nuestros procesos, mejorar
continuamente la calidad de nuestros servicios y brindarte una atención más cercana y oportuna."

#### Scenario: Texto institucional del cuerpo
- **WHEN** el servicio arma el email de la plantilla `ALTARECLAMOAUTG`
- **THEN** el cuerpo muestra el título "Inicio de solicitud", la confirmación con `[FECHA]`,
  `[TIPO_SOLICITUD]` y `[COD_RECLAMO]` resueltos, y los dos párrafos institucionales tal cual

#### Scenario: Servicio levanta un evento pendiente de la plantilla
- **WHEN** existe un `EVENTOS_NOTIFICACIONES` pendiente para la plantilla `ALTARECLAMOAUTG` y el
  servicio ejecuta `PROC_GET_EVENTO_NOTIF_PEND('ALTARECLAMOAUTG')`
- **THEN** el procedure devuelve el evento con `TIPO_NOTIFICACION = 'EMAIL'`,
  `CAMPO_DESTINATARIO = 'EMAIL'` y el `SSQL` del webservice `PROC_GET_DATOS_NOTIF_RECLAMO`, sin
  fallar por `CANT_INTERVALO` nulo

#### Scenario: Marcadores resueltos con el dataset
- **WHEN** el servicio reemplaza los marcadores de `ASUNTO` y `PLANTILLA` con la fila devuelta por
  `PROC_GET_DATOS_NOTIF_RECLAMO`
- **THEN** no queda ningún marcador `[...]` sin columna correspondiente en el dataset

### Requirement: Script de configuración portable e idempotente
El script de configuración por base DEBE resolver `COD_METODO_WEBSERVICE` buscando el webservice
`PROC_GET_DATOS_NOTIF_RECLAMO` por nombre en `METODOS_WEBSERVICES` y `COD_PLANTILLA_NOTIFICACION`
buscando por `EVENTO = 'ALTARECLAMOAUTG'` (o `GEN_ID(GEN_PLANTILLAS_NOTIFICACIONES, 1)` si no existe),
sin códigos fijos. DEBE poder ejecutarse más de una vez sin duplicar filas y NO DEBE insertar nada si
el webservice no existe en la base.

#### Scenario: Primera ejecución en una base
- **WHEN** se ejecuta el script en una base que tiene el webservice y no tiene la plantilla
- **THEN** queda exactamente una fila con `EVENTO = 'ALTARECLAMOAUTG'` en
  `PLANTILLAS_NOTIFICACIONES` y una fila en `PARAMS_PLANTILLAS_NOTIF` para ese código

#### Scenario: Re-ejecución
- **WHEN** se ejecuta el script en una base donde la plantilla `ALTARECLAMOAUTG` ya existe
- **THEN** se actualizan sus campos sobre el mismo `COD_PLANTILLA_NOTIFICACION`, sin crear una
  segunda fila ni un segundo parámetro

#### Scenario: Base sin el webservice
- **WHEN** se ejecuta el script en una base donde no existe el webservice
  `PROC_GET_DATOS_NOTIF_RECLAMO`
- **THEN** no se inserta ni modifica ninguna fila, y el `SELECT` de verificación del script no
  devuelve filas para `ALTARECLAMOAUTG`

### Requirement: Encolado de la notificación de alta
El sistema DEBE exponer, mediante el stored procedure
`PROC_PROGRAMAR_NOTIF_RECLAMO(P_COD_RECLAMO, P_COD_CLIENTE)` y el webservice del mismo nombre, el
encolado de la notificación `ALTARECLAMOAUTG` de un reclamo. El procedure DEBE resolver
`COD_PLANTILLA_NOTIFICACION` por `EVENTO = 'ALTARECLAMOAUTG'` (sin códigos fijos) y, si encola,
insertar una fila en `EVENTOS_NOTIFICACIONES` (`FECHA_HORA_CARGA` y `FECHA_HORA_PROGRAMACION` =
`CURRENT_TIMESTAMP`) y una en `PARAMS_EVENTOS_NOTIF` (`ORDEN = 1`, `NOMBRE = 'P_COD_RECLAMO'`,
`VALOR_ENTERO = P_COD_RECLAMO`). DEBE devolver `RESULTADO` (1 = encolado, 0 = no encolado) y
`MENSAJE_ERROR` con el motivo cuando no encola, sin lanzar excepción.

#### Scenario: Encolado exitoso
- **WHEN** se ejecuta con un reclamo existente del cliente `P_COD_CLIENTE`, el cliente tiene email,
  la plantilla `ALTARECLAMOAUTG` existe con `ACTIVO = 1` y el reclamo no tiene evento previo
- **THEN** devuelve `RESULTADO = 1` y queda exactamente una fila nueva en `EVENTOS_NOTIFICACIONES`
  para esa plantilla y una en `PARAMS_EVENTOS_NOTIF` con `VALOR_ENTERO = P_COD_RECLAMO`

#### Scenario: Plantilla inexistente o inactiva
- **WHEN** no existe plantilla con `EVENTO = 'ALTARECLAMOAUTG'` o tiene `ACTIVO` distinto de 1
- **THEN** devuelve `RESULTADO = 0` con el motivo en `MENSAJE_ERROR` y no inserta ninguna fila

#### Scenario: Reclamo inexistente o de otro cliente
- **WHEN** `P_COD_RECLAMO` no existe, o su primer mensaje pertenece a un cliente distinto de
  `P_COD_CLIENTE`
- **THEN** devuelve `RESULTADO = 0` con el motivo en `MENSAJE_ERROR` y no inserta ninguna fila

#### Scenario: Cliente sin email
- **WHEN** el cliente del reclamo tiene `CLIENTES.EMAIL` NULL o vacío
- **THEN** devuelve `RESULTADO = 0` con el motivo en `MENSAJE_ERROR` y no inserta ninguna fila

#### Scenario: Reclamo ya encolado
- **WHEN** ya existe en `PARAMS_EVENTOS_NOTIF` una fila de la plantilla `ALTARECLAMOAUTG` con
  `NOMBRE = 'P_COD_RECLAMO'` y `VALOR_ENTERO = P_COD_RECLAMO`
- **THEN** devuelve `RESULTADO = 0` con el motivo en `MENSAJE_ERROR` y no crea un segundo evento

### Requirement: Salida COD_RECLAMO de PROC_INSERT_RECLAMO_ARCHIVO
`PROC_INSERT_RECLAMO_ARCHIVO` DEBE devolver, además de `RESULTADO` y `MENSAJE_ERROR`, la columna
`COD_RECLAMO` con el reclamo creado por `PROC_INSERT_MENSAJE_RECLAMO` (`COD_RECLAMO_RES`), sin cambiar
sus parámetros de entrada ni el comportamiento de sus otras salidas.

#### Scenario: Alta con texto libre
- **WHEN** se ejecuta `PROC_INSERT_RECLAMO_ARCHIVO` con un cliente, categoría y mensaje válidos
- **THEN** devuelve `COD_RECLAMO` igual al reclamo creado en `DET_RECLAMOS_CLIENTES` para el mensaje
  insertado, y `RESULTADO`/`MENSAJE_ERROR` con los mismos valores que antes del cambio

### Requirement: Disparo desde el alta en autogestión
Al dar de alta una solicitud con el botón `CONTROL_FORM_100201508` de `abm/ingreso_reclamo`
(`CONTROL_FORM_100201508_CLICK`), el formulario DEBE llamar al webservice
`PROC_PROGRAMAR_NOTIF_RECLAMO` con el `COD_RECLAMO` devuelto por `PROC_INSERT_RECLAMO_ARCHIVO` y
`_usuario.COD_CLIENTE`, dentro del OK de esa llamada y solo si `COD_RECLAMO` vino cargado. El
encolado NO DEBE bloquear ni alterar el alta: si falla o devuelve `RESULTADO = 0`, el reclamo queda
grabado y el cliente ve el mismo mensaje de éxito, sin alertas adicionales.

#### Scenario: Alta con encolado
- **WHEN** el cliente envía su solicitud con `CONTROL_FORM_100201508` y `PROC_INSERT_RECLAMO_ARCHIVO`
  responde OK con `COD_RECLAMO`
- **THEN** se llama una sola vez a `PROC_PROGRAMAR_NOTIF_RECLAMO` para ese reclamo y el cliente ve
  el mensaje de éxito habitual

#### Scenario: Encolado no realizado
- **WHEN** el alta se graba OK pero el webservice de encolado falla, devuelve `RESULTADO = 0`, o
  `PROC_INSERT_RECLAMO_ARCHIVO` no devolvió `COD_RECLAMO`
- **THEN** el reclamo queda grabado, el cliente ve el mismo mensaje de éxito y el motivo solo queda
  en la consola del navegador

#### Scenario: Alta por el asistente con ítems de formulario
- **WHEN** el alta se hace por `guardarFormulario()` (`guardarResultadoReclamo`)
- **THEN** no se llama a `PROC_PROGRAMAR_NOTIF_RECLAMO`

#### Scenario: Respuesta de utilidad
- **WHEN** el cliente responde "resultó útil" o "no resultó útil" (`informacionUtil()`)
- **THEN** no se llama a `PROC_PROGRAMAR_NOTIF_RECLAMO`

# reconocimiento-semana Specification

## Purpose

Que el bloque "Reconocimiento de la semana" de `abm/dashboardDesarrollo` (banner
`HTMLBOX_RECONOCIMIENTO_SEMANA`) muestre los 3 reconocimientos del equipo con datos reales y en un
tiempo de carga comparable al resto del dashboard, en vez de quedar deshabilitado por un webservice
que no responde en tiempo razonable o por un sub-bloque sin datos.

## Requirements

### Requirement: El webservice de reconocimiento carga en tiempo comparable al resto del dashboard
El webservice `PROC_GET_DASH_DES_RECONOC` (`COD_METODO_WEBSERVICE` 1704240), invocado desde el
`FORM_ONLOAD` de `abm/dashboardDesarrollo`, SHALL responder en un tiempo comparable al de los otros 5
webservices del mismo dashboard (`PROC_GET_DASH_DES_RESUMEN`, `PROC_GET_DASH_DES_TENDENCIA`,
`PROC_GET_DASH_DES_TIEMPO_RES`, `PROC_GET_DASH_DES_BACKLOG`, `PROC_GET_DASH_DES_CALIDAD`), no varios
segundos por encima.

#### Scenario: El dashboard carga el bloque de reconocimiento sin demora anómala
- **WHEN** un usuario abre `abm/dashboardDesarrollo` y el `FORM_ONLOAD` dispara las 6 llamadas a
  `WebserviceJKMT.Ejecutar`
- **THEN** la respuesta de `PROC_GET_DASH_DES_RECONOC` llega en un tiempo del mismo orden que la de
  los otros 5 webservices del dashboard, sin que el bloque "Reconocimiento de la semana" quede
  visiblemente atrasado respecto del resto

### Requirement: El período de reconocimiento es la semana calendario actual

`PROC_GET_DASH_DES_RECONOC` SHALL calcular el período evaluado por "Mejor Desarrollador" y "Destrabó
el más viejo" como la semana calendario en curso -- desde el lunes hasta el domingo de la semana en la
que cae `CURRENT_DATE` -- en lugar de una ventana móvil de los últimos 7 días
(`CURRENT_DATE - 7` a `CURRENT_DATE`). `PERIODO_DESDE`/`PERIODO_HASTA` SHALL reflejar ese lunes y ese
domingo.

#### Scenario: Un lunes recién arrancado, el período no arrastra la semana anterior

- **WHEN** `CURRENT_DATE` es un lunes y `PROC_GET_DASH_DES_RECONOC` calcula el período
- **THEN** `PERIODO_DESDE` es ese mismo lunes y `PERIODO_HASTA` es el domingo de esa semana, y
  `MEJOR_DEV_*`/`TICKET_VIEJO_*` solo consideran datos de ese lunes en adelante (por ejemplo: tareas
  cerradas/tickets cerrados de días anteriores, aunque hayan caído dentro de los últimos 7 días de la
  ventana vieja, no se cuentan)

#### Scenario: Un miércoles, el período cubre lo transcurrido de la semana calendario, no 7 días hacia atrás

- **WHEN** `CURRENT_DATE` es un miércoles y `PROC_GET_DASH_DES_RECONOC` calcula el período
- **THEN** `MEJOR_DEV_*`/`TICKET_VIEJO_*` consideran datos desde el lunes de esa semana hasta hoy (3
  días), no desde 7 días atrás (lo que hubiera incluido días de la semana calendario anterior)

### Requirement: Los 3 sub-bloques de reconocimiento muestran datos reales
El bloque `HTMLBOX_RECONOCIMIENTO_SEMANA` SHALL mostrar datos reales, no vacíos ni placeholders, para
sus 3 sub-bloques: "Mejor Desarrollador" (`MEJOR_DEV_*`), "Destrabó el más viejo" (`TICKET_VIEJO_*`) y
"Racha sin reaperturas" (`RACHA_DIAS_SIN_REAPERTURAS`), cuando existan datos reales que lo justifiquen
en la semana calendario actual. `TICKET_VIEJO_DEV_ALIAS` SHALL resolver al desarrollador que
efectivamente ejecutó la acción de finalizar el ticket más viejo (usuario logueado que insertó el
registro en `DET_RECLAMOS_CLIENTES` con `FINALIZADO=1`/`CERRADO=1`, mapeado vía
`MENSAJES_CLIENTES.COD_USUARIO` → `USUARIOS.COD_DESARROLLADOR` → `DESARROLLADORES.ALIAS`), no a un
desarrollador inferido por tener una tarea de `ASIGNACION_JK3` con `PORCENTAJE_FIN = 100` asociada al
ticket.

#### Scenario: Los 3 sub-bloques quedan pintados con datos reales
- **WHEN** `pintarReconocimientoSemana` recibe la respuesta de `PROC_GET_DASH_DES_RECONOC` con datos
  reales de la semana calendario actual
- **THEN** los 3 sub-bloques ("Mejor Desarrollador", "Destrabó el más viejo", "Racha sin
  reaperturas") muestran esos valores, sin quedar ninguno vacío o con el placeholder del mockup

#### Scenario: Sin ticket que matchee el criterio de "destrabó el más viejo" en el período
- **WHEN** no existe ningún ticket cerrado en la semana calendario actual que cumpla el criterio de
  `TICKET_VIEJO_*` (no hay backlog viejo destrabado en lo que va de la semana)
- **THEN** el sub-bloque "Destrabó el más viejo" muestra un estado explícito de "sin datos en la
  semana" (no "en los últimos 7 días") en vez de quedar en blanco o mostrar un valor incorrecto

#### Scenario: TICKET_VIEJO_DEV_ALIAS se resuelve por quién finalizó el ticket, no por tareas 100% completas
- **WHEN** el ticket más viejo de la semana calendario actual fue cerrado por un usuario pero no
  tiene ninguna tarea de `ASIGNACION_JK3` con `PORCENTAJE_FIN = 100` asociada (`TICKET_VIEJO_CANT_TAREAS`
  puede ser 0)
- **THEN** `PROC_GET_DASH_DES_RECONOC` igual devuelve `TICKET_VIEJO_DEV_ALIAS` poblado con el alias
  del desarrollador correspondiente al usuario que ejecutó la finalización, en vez de dejarlo vacío

### Requirement: El sub-bloque "Destrabó el más viejo" muestra avatar y alias con la misma jerarquía visual que "Mejor Desarrollador"
En `eventos/170421184-FORM_SCRIPTS.js`, la función que pinta `HTMLBOX_RECONOCIMIENTO_SEMANA` SHALL
mostrar en el círculo de avatar (`#reconocimiento-ticket-viejo-iniciales`) las iniciales del
desarrollador resuelto en `TICKET_VIEJO_DEV_ALIAS`, nunca el número de ticket, y SHALL mostrar el
alias como texto principal visible (misma jerarquía que `#reconocimiento-mejor-dev-nombre` en el
sub-bloque "Mejor Desarrollador"), no solo mezclado condicionalmente dentro del texto de detalle
secundario. El círculo de avatar de "Destrabó el más viejo"
(`#reconocimiento-ticket-viejo-iniciales`) SHALL mostrar 2 iniciales -- primera letra de cada palabra
del alias si tiene 2+ palabras, o los primeros 2 caracteres si el alias es una sola palabra (mismo
criterio que `getIniciales` de `abm/misTareas`) -- en vez de 1 sola letra, y SHALL usar como
`background-color` el `TICKET_VIEJO_COLOR_PERFIL_JK` real del desarrollador resuelto, con fallback
`#3B82F6` si viniera nulo, en vez del `#F1F5F9` fijo hardcodeado en `form.html`. (`TICKET_VIEJO_COLOR_PERFIL_JK`,
sin `_DEV`, en vez de `TICKET_VIEJO_DEV_COLOR_PERFIL_JK`: este último son 32 caracteres, supera el
límite de 31 de esta base Firebird -- decisión explícita del desarrollador tras el error SQL -104 al
aplicar el script.)

Ambos sub-bloques SHALL armar su círculo de avatar (`#reconocimiento-mejor-dev-iniciales` /
`#reconocimiento-ticket-viejo-iniciales`) con la función de plantilla `construirAvatarUsuario` (la
misma que usan otras pantallas del sistema, ej. `dashboardTicketsInterno`), con tamaño `2` (más
grande que el tamaño `1` que usa `dashboardTicketsInterno`), pasándole `MEJOR_DEV_FOTO_USUARIO` /
`TICKET_VIEJO_FOTO_USUARIO` cuando `PROC_GET_DASH_DES_RECONOC` los devuelva poblados, en vez de
armar el círculo de iniciales a mano. Cuando el campo de foto correspondiente venga nulo o vacío,
`construirAvatarUsuario` SHALL caer al mismo fallback de iniciales + color de perfil (con
`#3B82F6` si este último también viniera nulo) que ya aplicaba antes de este requirement.

`MEJOR_DEV_ALIAS`/`TICKET_VIEJO_DEV_ALIAS` (el texto principal y la base de las iniciales de cada
sub-bloque) SHALL resolverse priorizando el nombre real del usuario asociado
(`USUARIOS.NOMBRE`) sobre el alias de desarrollador (`DESARROLLADORES.ALIAS`/`NOMBRE`) cuando ese
usuario existe, y SHALL caer al criterio de alias anterior (`COALESCE(DV.ALIAS, DV.NOMBRE, '')`)
solo cuando no hay usuario asociado.

Cuando un sub-bloque no tiene ningún reconocido en el período (`MEJOR_DEV_COD_DESARROLLADOR = -1`
para "Mejor Desarrollador", `TICKET_VIEJO_COD_RECLAMO = -1` para "Destrabó el más viejo"), ese
sub-bloque SHALL NOT mostrar ningún círculo de avatar — ni con foto, ni con iniciales, ni con el
color de fallback — y SHALL mostrar en su lugar un mensaje de vacío custom en el texto principal y
de detalle (no un guion ni un círculo vacío). Este caso es distinto del descripto en el escenario
"No se puede resolver ningún desarrollador": ahí sí hay un reconocido/ticket, solo falta poder
resolver el desarrollador asociado, y el fallback de iniciales "?" se sigue mostrando sin cambios.

#### Scenario: TICKET_VIEJO_DEV_ALIAS viene poblado
- **WHEN** `PROC_GET_DASH_DES_RECONOC` devuelve `TICKET_VIEJO_DEV_ALIAS` con un alias válido
- **THEN** `#reconocimiento-ticket-viejo-iniciales` muestra las iniciales de ese alias (no
  `T-<TICKET_VIEJO_COD_RECLAMO>`), y el alias aparece como texto principal visible, con la misma
  jerarquía que tiene el alias en el sub-bloque "Mejor Desarrollador"

#### Scenario: No se puede resolver ningún desarrollador
- **WHEN** `PROC_GET_DASH_DES_RECONOC` devuelve `TICKET_VIEJO_DEV_ALIAS` vacío o nulo (ni siquiera el
  usuario que finalizó pudo mapearse a un desarrollador)
- **THEN** `#reconocimiento-ticket-viejo-iniciales` muestra un fallback explícito definido para ese
  caso (no el número de ticket), y el resto del sub-bloque sigue mostrando la información disponible
  del ticket (`TICKET_VIEJO_COD_RECLAMO` y detalle) sin quedar en blanco

#### Scenario: Alias de una sola palabra muestra 2 iniciales, no 1
- **WHEN** el alias resuelto para "Mejor Desarrollador" o "Destrabó el más viejo" es una sola palabra
  (por ejemplo, "BAUTISTAR")
- **THEN** el círculo de avatar correspondiente muestra los primeros 2 caracteres del alias en
  mayúsculas (por ejemplo, "BA"), no 1 sola letra

#### Scenario: El avatar usa el color de perfil real del desarrollador
- **WHEN** `PROC_GET_DASH_DES_RECONOC` devuelve `MEJOR_DEV_COLOR_PERFIL_JK` y/o
  `TICKET_VIEJO_COLOR_PERFIL_JK` con un valor no nulo
- **THEN** el círculo de avatar correspondiente usa ese valor como `background-color`, en vez del
  gris fijo `#F1F5F9`

#### Scenario: Color de perfil nulo cae al color de fallback
- **WHEN** `MEJOR_DEV_COLOR_PERFIL_JK` o `TICKET_VIEJO_COLOR_PERFIL_JK` viene nulo o vacío
- **THEN** el círculo de avatar correspondiente usa `#3B82F6` como `background-color`, sin quedar
  transparente ni sin color

#### Scenario: Mejor Desarrollador tiene foto de perfil cargada
- **WHEN** `PROC_GET_DASH_DES_RECONOC` devuelve `MEJOR_DEV_FOTO_USUARIO` con un valor no vacío
- **THEN** el avatar de "Mejor Desarrollador" muestra esa foto real, renderizada por
  `construirAvatarUsuario`, en vez del círculo de iniciales sobre color

#### Scenario: Mejor Desarrollador sin foto de perfil cae al fallback de iniciales y color
- **WHEN** `PROC_GET_DASH_DES_RECONOC` devuelve `MEJOR_DEV_FOTO_USUARIO` nulo o vacío, pero
  `MEJOR_DEV_COD_DESARROLLADOR` es distinto de `-1`
- **THEN** el avatar de "Mejor Desarrollador" muestra el círculo de iniciales sobre
  `MEJOR_DEV_COLOR_PERFIL_JK` (o `#3B82F6` si también viniera nulo), igual que el comportamiento
  anterior a este requirement

#### Scenario: Destrabó el más viejo tiene foto de perfil cargada
- **WHEN** `PROC_GET_DASH_DES_RECONOC` devuelve `TICKET_VIEJO_FOTO_USUARIO` con un valor no vacío
- **THEN** el avatar de "Destrabó el más viejo" muestra esa foto real, renderizada por
  `construirAvatarUsuario`, en vez del círculo de iniciales sobre color

#### Scenario: Destrabó el más viejo sin foto de perfil cae al fallback de iniciales y color
- **WHEN** `PROC_GET_DASH_DES_RECONOC` devuelve `TICKET_VIEJO_FOTO_USUARIO` nulo o vacío, pero
  `TICKET_VIEJO_DEV_ALIAS` viene poblado
- **THEN** el avatar de "Destrabó el más viejo" muestra el círculo de iniciales sobre
  `TICKET_VIEJO_COLOR_PERFIL_JK` (o `#3B82F6` si también viniera nulo), igual que el comportamiento
  anterior a este requirement

#### Scenario: Mejor Desarrollador sin ningún desarrollador en el período
- **WHEN** `PROC_GET_DASH_DES_RECONOC` devuelve `MEJOR_DEV_COD_DESARROLLADOR = -1`
- **THEN** "Mejor Desarrollador" no muestra ningún círculo de avatar (ni iniciales ni color de
  fallback) y muestra un mensaje de vacío custom ("Sin datos en el período" como texto principal,
  "Ningún desarrollador con tareas cerradas esta semana." como detalle)

#### Scenario: Destrabó el más viejo sin ningún ticket cerrado en el período
- **WHEN** `PROC_GET_DASH_DES_RECONOC` devuelve `TICKET_VIEJO_COD_RECLAMO = -1`
- **THEN** "Destrabó el más viejo" no muestra ningún círculo de avatar (deja de mostrar el "-" sobre
  color gris) y sigue mostrando su mensaje de vacío custom existente ("Sin datos en el período" /
  "Ningún ticket cerrado esta semana.")

#### Scenario: El desarrollador reconocido tiene usuario asociado con nombre real
- **WHEN** `MEJOR_DEV_COD_DESARROLLADOR`/el desarrollador de `TICKET_VIEJO_DEV_ALIAS` tiene un
  usuario asociado con `USUARIOS.NOMBRE` poblado (ej. "Bautista Rodriguez")
- **THEN** el texto principal del sub-bloque y las iniciales de su avatar usan ese nombre real (ej.
  "BR"), no el alias de `DESARROLLADORES` (ej. "BAUTISTAR" → "BA")

#### Scenario: El desarrollador reconocido no tiene usuario asociado
- **WHEN** el desarrollador resuelto no tiene ningún `USUARIOS` asociado (`USUARIOS.COD_DESARROLLADOR`
  no matchea)
- **THEN** el texto principal y las iniciales del sub-bloque correspondiente caen al criterio
  anterior a este requirement (`COALESCE(DV.ALIAS, DV.NOMBRE, '')`), sin quedar vacíos

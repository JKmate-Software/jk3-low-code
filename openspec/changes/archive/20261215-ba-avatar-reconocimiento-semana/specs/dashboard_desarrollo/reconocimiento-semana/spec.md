## MODIFIED Requirements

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
`#3B82F6` si viniera nulo, en vez del `#F1F5F9` fijo hardcodeado en `form.html`.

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

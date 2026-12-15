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

El sub-bloque "Mejor Desarrollador" SHALL armar su círculo de avatar
(`#reconocimiento-mejor-dev-iniciales`) con la función de plantilla `construirAvatarUsuario` (la
misma que usan otras pantallas del sistema, ej. `dashboardTicketsInterno`), pasándole
`MEJOR_DEV_FOTO_USUARIO` cuando `PROC_GET_DASH_DES_RECONOC` lo devuelva poblado, en vez de armar el
círculo de iniciales a mano. Cuando `MEJOR_DEV_FOTO_USUARIO` venga nulo o vacío, `construirAvatarUsuario`
SHALL caer al mismo fallback de iniciales + `MEJOR_DEV_COLOR_PERFIL_JK` (con `#3B82F6` si este último
también viniera nulo) que ya aplicaba antes de este requirement.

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
- **WHEN** `PROC_GET_DASH_DES_RECONOC` devuelve `MEJOR_DEV_FOTO_USUARIO` nulo o vacío
- **THEN** el avatar de "Mejor Desarrollador" muestra el círculo de iniciales sobre
  `MEJOR_DEV_COLOR_PERFIL_JK` (o `#3B82F6` si también viniera nulo), igual que el comportamiento
  anterior a este requirement

## MODIFIED Requirements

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

## ADDED Requirements

### Requirement: El sub-bloque "Destrabó el más viejo" muestra avatar y alias con la misma jerarquía visual que "Mejor Desarrollador"
En `eventos/170421184-FORM_SCRIPTS.js`, la función que pinta `HTMLBOX_RECONOCIMIENTO_SEMANA` SHALL
mostrar en el círculo de avatar (`#reconocimiento-ticket-viejo-iniciales`) las iniciales del
desarrollador resuelto en `TICKET_VIEJO_DEV_ALIAS`, nunca el número de ticket, y SHALL mostrar el
alias como texto principal visible (misma jerarquía que `#reconocimiento-mejor-dev-nombre` en el
sub-bloque "Mejor Desarrollador"), no solo mezclado condicionalmente dentro del texto de detalle
secundario.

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

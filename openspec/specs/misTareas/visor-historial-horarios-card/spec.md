# visor-historial-horarios-card Specification

## Purpose

Mostrar el historial de horarios de una tarea como una lista de cards individuales, con
identificación visual inmediata del estado de la tarea en cada tramo registrado, en lugar de
filas de texto plano sin diferenciación por estado.

## Requirements

### Requirement: Card individual por registro de horario
El panel "Control de horarios" del detalle de una tarea en `misTareas` (`visorHistorial()`,
renderizado sobre `#contenedor-historial`) SHALL mostrar cada registro devuelto por
`GET_HORARIOS_ASIGNACION` como un card individual, en reemplazo del bloque separado por
`border-bottom` usado anteriormente.

#### Scenario: Historial con múltiples registros
- **WHEN** el webservice `GET_HORARIOS_ASIGNACION` devuelve más de un registro de horario para la
  tarea abierta
- **THEN** `visorHistorial()` renderiza un card separado por cada registro dentro de
  `#contenedor-historial`

### Requirement: Borde izquierdo coloreado según estado
Cada card SHALL tener un borde izquierdo cuyo color coincide con el color del badge de
`ESTADO_ASIGNACION` resuelto vía `getEstiloEstado()`/`ESTILOS_ESTADO`
(`Portal de Tickets/plantilla.js`). Para los estados `POR INICIAR` y `ARCHIVADO` (sin entrada
propia en `ESTILOS_ESTADO`), el borde SHALL ser gris `#888888` en lugar de recurrir al color
`_default`.

#### Scenario: Estado con color de badge definido
- **WHEN** un registro de horario tiene `ESTADO_ASIGNACION` igual a `INICIADA`
- **THEN** el borde izquierdo del card correspondiente usa el mismo color que la clase
  `badge-azul` (`#B3D4FF`)

#### Scenario: Estado sin color de badge propio
- **WHEN** un registro de horario tiene `ESTADO_ASIGNACION` igual a `POR INICIAR` o `ARCHIVADO`
- **THEN** el borde izquierdo del card usa el color gris `#888888`, sin aplicar la clase badge
  `_default` de `ESTILOS_ESTADO` como color de borde

### Requirement: Layout de 2 columnas dentro del card
Cada card SHALL dividirse en dos columnas separadas por una línea vertical: la columna izquierda
muestra la fecha (en negrita) y la hora del tramo (`HORARIO_INICIO`/`HORARIO_FIN`, en estilo más
sutil que la fecha); la columna derecha muestra, en 3 filas, `TIPO_ASIGNACION` + badge de
`ESTADO_ASIGNACION`, luego `ALIAS_USUARIO` + avance (`PORCENTAJE_INI% -> PORCENTAJE_FIN%`), y por
último un ícono de inicio (verde) junto a `NOTA` y/o un ícono de cierre (rojo) junto a `NOTA_FIN`
(sin badge, para no sobrecargar el card de badges).

#### Scenario: Registro con nota de inicio y de cierre
- **WHEN** un registro de horario tiene valores no vacíos en `NOTA` y `NOTA_FIN`
- **THEN** la tercera fila de la columna derecha muestra el ícono de inicio junto a `NOTA`, seguido
  de "|" y el ícono de cierre junto a `NOTA_FIN`

#### Scenario: Registro sin notas
- **WHEN** un registro de horario no tiene valor en `NOTA` ni en `NOTA_FIN`
- **THEN** el card no muestra la tercera fila de la columna derecha (ni badges vacíos ni espacio
  en blanco reservado para ella)

### Requirement: Badge de horas trabajadas
Cada card SHALL mostrar, en su esquina superior derecha, un badge con ícono de reloj y el valor de
`HORAS_TRABAJADAS`. El badge SHALL usar la clase `badge-verde` salvo cuando `HORAS_TRABAJADAS` sea
exactamente `"0:00"`, en cuyo caso SHALL usar únicamente la clase `badge` (sin color).

#### Scenario: Horas trabajadas mayores a cero
- **WHEN** un registro de horario tiene `HORAS_TRABAJADAS` igual a `"4:00"`
- **THEN** el badge de horas del card usa la clase `badge-verde` y muestra el texto `4:00`

#### Scenario: Sin horas trabajadas registradas
- **WHEN** un registro de horario tiene `HORAS_TRABAJADAS` igual a `"0:00"`
- **THEN** el badge de horas del card usa únicamente la clase `badge` (sin `badge-verde`)

### Requirement: Distinción visual de registros editados manualmente

Cuando `GET_HORARIOS_ASIGNACION` devuelve un registro con `ES_EDITADO_MANUAL = 1`,
`visorHistorial()` SHALL distinguir ese card de los generados por inicio/pausa automáticos con un
borde izquierdo gris (`#888888`, el mismo gris que usan los registros sin color de badge propio) y
SHALL reemplazar el contenido completo de la columna derecha del card (tipo/estado, alias/avance,
notas) por el texto "Editado por: `MOTIVO_EDICION_MANUAL`", centrado verticalmente. Si el registro
trae `DURACION_ANTERIOR_MIN`, SHALL mostrar además, debajo del motivo, la duración anterior y la
actual en formato "antes -> después" (mismo patrón que "Avance: X% -> Y%").

#### Scenario: Card de un registro editado manualmente
- **WHEN** un registro de horario tiene `ES_EDITADO_MANUAL` igual a `1`
- **THEN** el card correspondiente en `#contenedor-historial` tiene borde izquierdo gris y su
  columna derecha muestra únicamente "Editado por: " seguido del texto de `MOTIVO_EDICION_MANUAL`,
  sin el tipo/estado/avance/notas que muestra un card normal

#### Scenario: Card con duración anterior registrada
- **WHEN** un registro editado manualmente trae `DURACION_ANTERIOR_MIN` con un valor
- **THEN** debajo del motivo se muestra la duración anterior y la duración actual separadas por una
  flecha, igual que el patrón de Avance

#### Scenario: Card de un registro sin edición manual
- **WHEN** un registro de horario tiene `ES_EDITADO_MANUAL` igual a `0` o nulo
- **THEN** el card se renderiza igual que hoy (tipo/estado/avance/notas en la columna derecha), sin
  borde gris forzado ni el texto de edición manual

## Context

Ver `proposal.md` - Why/What Changes para la motivación completa. Puntos relevantes para el diseño:

- El código fuente de la app de tickets/tareas (frontend + backend) no está checkout en este repo
  (repo de planificación OpenSpec puro, ver `proposal.md` - Impact); este diseño se apoya en la
  descripción funcional de la tarea JKmate #6143, no en lectura directa del modelo de datos real.
- El solicitante dejó la decisión de persistencia abierta, pero ya adelantó su hipótesis ("campo
  nuevo en la tabla de usuarios") y pidió confirmarla contra la solución más óptima.
- No hay requisito de historial de colores ni de reasignación: el color se fija una vez y no cambia.

## Goals / Non-Goals

**Goals:**
- Definir dónde y cómo se persiste el color fijo del usuario.
- Definir el algoritmo de asignación por "rondas" de forma determinística y fácil de razonar (sin
  estado adicional más allá de "cuántas veces se usó cada color hasta ahora").
- Definir cuándo corre la asignación (alta de usuario / backfill de usuarios existentes) sin
  intervención manual.

**Non-Goals:**
- No se diseña el detalle visual (tamaño, forma) de los 6 indicadores de UI — solo su color, que
  pasa a leer el color del usuario en vez de un valor fijo azul.
- No se diseña edición manual de color por parte del usuario (explícitamente fuera de alcance).
- No se diseña un mecanismo de historial de asignaciones de color.

## Decisions

### 1. Persistencia: campo nuevo en la tabla de usuarios (Opción 1 del solicitante)

**Confirmado contra el esquema real (instancia `jk3-CREAR`):** la tabla de usuarios es `USUARIOS`
(PK `COD_USUARIO`, generador `GEN_USUARIOS`). Ya tiene dos columnas de color previas,
`COLOR_FONDO_JK INTEGER` y `COLOR_BARRA_JK INTEGER` (valores tipo `TColor`, no hex) — no se reutiliza
ese tipo porque el spec fija la paleta en hex `#RRGGBB` y el consumo es web (sin necesidad de
convertir). Se adopta un campo nuevo `COLOR_PERFIL_JK VARCHAR(7)` (siete caracteres alcanza para
`#RRGGBB`, sufijo `_JK` siguiendo la convención ya usada por `COLOR_FONDO_JK`/`COLOR_BARRA_JK`) en la
tabla `USUARIOS` existente, en vez de una tabla aparte de asignación — nombre y tipo siguiendo la
convención Firebird del repo (`UPPER_SNAKE_CASE`, texto corto → `VARCHAR(n)`, ver
`convenciones-jkmate:firebird-conventions`).

**Por qué:** no hay requisito de historial de asignaciones, y la regla de negocio ("se asigna una
vez y no cambia más") encaja naturalmente con un campo simple: un solo lugar para leer/escribir, sin
joins adicionales en cada pantalla que hoy ya lee datos del usuario (ABM/detalle de ticket, chats,
"Mis tareas", "pendientes por responsable", "otras tareas del ticket").

**Alternativa considerada:** tabla aparte `USUARIO_COLOR` (`COD_USUARIO`, `COLOR`,
`FECHA_ASIGNACION`). Se descarta porque solo aporta valor si se necesitara historial de asignaciones
o si la tabla de usuarios estuviera compartida/replicada entre sistemas de forma que no convenga
tocarla — ninguno de los dos casos aplica según lo relevado en la tarea.

**Pendiente de confirmar contra el esquema real** (ver Open Questions): nombre exacto de la tabla de
usuarios y si ya existe una convención de columna para atributos "fijos, uno por usuario" similares
que debiera reutilizarse en vez de crear una nueva.

### 2. Algoritmo de asignación: contador de uso por color + sorteo dentro de la ronda actual

Se modela como: por cada uno de los 32 colores de la paleta se mantiene implícitamente "cuántos
usuarios lo tienen asignado actualmente" (se puede calcular con un `COUNT` agrupado por
`COLOR_PERFIL` sobre la tabla de usuarios, sin necesidad de una tabla de contadores separada). Al
asignar:

1. Buscar el mínimo de usos entre los 32 colores de la paleta.
2. Tomar el subconjunto de colores que están en ese mínimo (los "aún no usados en la ronda actual",
   en la formulación del pedido).
3. Sortear uno al azar dentro de ese subconjunto.

Esto es equivalente al mecanismo de "rondas" descripto en la tarea (ronda = ciclo hasta que todos los
colores llegan al mismo conteo) pero sin necesitar una tabla de estado de ronda: el conteo agrupado
sobre la tabla de usuarios ya refleja en qué punto de la ronda está cada color. Si dos corridas de
asignación ocurren en paralelo, un usuario podría en el peor caso terminar con un color que ya
empataba en mínimo con otro recién asignado — aceptable porque el requisito es "reparto parejo, sin
diferencia de 2 o más repeticiones", no un orden estricto de ronda.

**Alternativa considerada:** guardar explícitamente el estado de la ronda actual (qué colores ya se
repartieron en esta ronda). Se descarta por agregar un objeto de estado extra sin necesidad: el
conteo agrupado ya es equivalente y más simple de mantener consistente.

### 3. Estructura de SPs: lógica de asignación en un privado, invocado desde el login (`PROC_GET_USUARIO_JK3`)

**Confirmado contra el esquema real:** no existe un SP de "alta de usuario" identificable (se buscó
por los patrones `GRABAR_USUARIO`, `ALTA_USUARIO`, `INSERT_USUARIO`, `SET_USUARIO` en la instancia
`jk3-CREAR`, sin resultados) ni un form de JK3-ADA de "usuarios" checkouteado en este repo. En cambio,
sí existe `PROC_GET_USUARIO_JK3`: el SP de login de toda la plataforma (recibe alias+clave, hace
`SELECT` contra `USUARIOS` y devuelve el set de columnas que queda expuesto como la variable global
`_usuario` en el JS de los forms/apps). Se decide, con el desarrollador, enganchar la asignación ahí
en vez de perseguir un SP de alta inexistente.

Siguiendo la convención Firebird del repo (`convenciones-jkmate:firebird-conventions`), la lógica de
"elegir el color menos usado de la paleta, con sorteo entre empatados" se implementa como un SP
**privado** (`PRV_ASIG_COLOR_PERFIL_JK`, invocado solo por otro SP dentro de la misma transacción, sin
el contrato `RESULTADO`/`MENSAJE_ERROR`, señalizando error con `EX_*` si hiciera falta) llamado desde
`PROC_GET_USUARIO_JK3` — no se expone como SP público nuevo, porque no lo invoca la app externa
directamente.

Para el backfill de usuarios existentes sin color, al ser una operación puntual de una sola corrida
(no un flujo invocado por la app en cada request), se resuelve con un script de datos ejecutado una
vez vía el protocolo de `db-scripts/` (ver tasks.md) en lugar de un SP público nuevo — evita agregar
un `PROC_*` permanente al catálogo para algo que corre una sola vez. Se mantiene aunque el login ya
asigne en el primer uso, porque el requirement de backfill (spec.md) exige cubrir *todos* los usuarios
existentes sin `COLOR_PERFIL_JK` en una sola corrida, incluyendo usuarios inactivos que podrían no
volver a loguearse nunca — la asignación perezosa en el login sola no lo garantiza.

### 4. Disparo de la asignación: primer login (perezoso) + backfill de usuarios existentes sin color

- **Alta de usuario nuevo / primer uso:** no se modifica un SP de alta (no existe uno identificable).
  En su lugar, `PROC_GET_USUARIO_JK3` (login) chequea `COLOR_PERFIL_JK` del usuario que se está
  logueando: si viene `NULL`, invoca `PRV_ASIG_COLOR_PERFIL_JK`, persiste el resultado con un
  `UPDATE USUARIOS` y lo devuelve ya en la misma respuesta (así `_usuario.COLOR_PERFIL_JK` queda
  disponible desde el primer login, sin depender de que exista un SP de alta separado).
- **Usuarios existentes sin color:** se corre una vez un backfill (script) que recorre los usuarios
  con `COLOR_PERFIL_JK` nulo y les asigna color con el mismo algoritmo, en un orden estable (por
  `COD_USUARIO`) para que el resultado sea reproducible si hiciera falta revisar la corrida. Cubre a
  los usuarios que no vuelvan a loguearse, cosa que la asignación perezosa del login no garantiza por
  sí sola.

**Por qué:** cubre tanto el caso de usuarios nuevos (vía login, sin necesitar un SP de alta que no se
encontró) como los ya existentes (vía backfill de una sola corrida) sin requerir intervención manual
por usuario, cumpliendo el criterio de aceptación de "sin intervención manual" en ambos casos.

## Risks / Trade-offs

- **[Riesgo] No hay acceso al esquema real de la tabla de usuarios desde este repo de planificación**
  → Mitigación: nombre de tabla/columna y punto exacto del código de alta de usuario a confirmar
  contra el modelo real al implementar (ver Open Questions); no bloquea la especificación de
  comportamiento (independiente del nombre físico de columna).
- **[Riesgo] Condición de carrera si dos usuarios se dan de alta en el mismo instante** → Mitigación:
  aceptable dado el criterio de aceptación ("ningún color debería tener 2 o más repeticiones de
  diferencia"), que tolera un desbalance mínimo; no se diseña locking adicional para este caso.
- **[Trade-off] Calcular el conteo por color con `COUNT` agrupado en cada asignación** en vez de
  mantener un contador materializado → más simple y siempre consistente con el estado real de la
  tabla de usuarios, a costa de un `COUNT` extra por alta de usuario (evento poco frecuente, sin
  impacto de performance relevante).

## Open Questions

Resueltas durante la implementación (ver Decisiones 1, 3 y 4):
- Tabla: `USUARIOS`. Columna: `COLOR_PERFIL_JK VARCHAR(7)`.
- No existe SP de alta de usuario identificable → la asignación se dispara desde `PROC_GET_USUARIO_JK3`
  (login) de forma perezosa, más un backfill de una sola corrida para usuarios existentes.

### 5. Descubierto durante 2.3/2.5/2.6: `DESARROLLADORES` es una identidad separada de `USUARIOS`

El sistema de tareas/asignaciones que consume `misTareas` (`ASIGNACION_JK3`, `MENSAJES_ASIGNACION`,
`GET_ASIGNACION_DESARROLLADORES`) identifica personas por `DESARROLLADORES.COD_DESARROLLADOR`, no por
`USUARIOS.COD_USUARIO` — tabla no contemplada por el spec original. Solo 56/366 `DESARROLLADORES`
tienen un `USUARIOS.COD_DESARROLLADOR` que los vincula (FK débil, no confiable como único criterio).

**Pedido explícito del desarrollador durante la implementación:** una misma persona debe tener el
mismo color en ambas tablas (ej. usuario `BAUTISTAR` y desarrollador `BAUTISTAR` con el mismo color),
no dos colores independientes.

**Decisión:** se agrega `DESARROLLADORES.COLOR_PERFIL_JK VARCHAR(7)` (misma paleta de 32 colores). Se
extiende `PRV_ASIG_COLOR_PERFIL_JK` para recibir un alias/nombre de búsqueda: si encuentra una persona
ya coloreada en `USUARIOS` (por `ALIAS`) o `DESARROLLADORES` (por `NOMBRE`) con ese mismo valor, reusa
su color; si no, sortea uno nuevo contando el uso combinado de ambas tablas como un solo pool (no dos
repartos independientes, para que el "reparto parejo" sea sobre toda la población real de personas).

**Cómo se detectó la clave de matching:** `DESARROLLADORES.ALIAS` está vacío en 359/366 filas (no
sirve). En cambio `DESARROLLADORES.NOMBRE` a veces guarda el mismo valor que `USUARIOS.ALIAS` (caso
confirmado: `NOMBRE`/`ALIAS` = `'BAUTISTAR'` en ambas tablas, con `COD_DESARROLLADOR` también
coincidente) — se usa como clave de texto, sabiendo que solo matchea para la minoría de casos donde
ambos registros existen para la misma persona; el resto sortea un color nuevo del pool combinado.

**Disparo de la asignación:** no se encontró SP de alta/login de `DESARROLLADOR` (se buscó
`ALTA_DESARROLLADOR`, `LOGIN_DESARROLLADOR` sin resultados). Se engancha en `PROC_GET_DESARROLLADORES`
(listado de referencia de desarrolladores, usado por `misTareas`) de forma perezosa, igual que el login
de `USUARIOS`, más un backfill de una sola corrida para los 366 desarrolladores existentes.

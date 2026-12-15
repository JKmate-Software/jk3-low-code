## Context

Ver `proposal.md` - Why. Contexto técnico adicional relevante para las decisiones de este documento:

- `codDesarrolladorFiltro` (declarado línea 3 de `170421183-FORM_SCRIPTS.js`) ya es la variable
  correcta de "desarrollador vigente según el modo de vista": se inicializa a `codDesarrollador`
  (el logueado) tanto para no-admins como para admins sin filtros en la URL (línea 96), y sólo pasa
  a `undefined` cuando un admin limpia explícitamente el filtro (`CONTROL_FORM_17042400`, línea
  153-159 de `FORM_ONLOAD.js`) o llega una URL compartida sin `desarrollador`. `recargarTareas()` ya
  la usa como `IN_COD_DESARROLLADOR` de `GET_ASIGNACION_DESARROLLADORES`. `recargarTareaEnCurso()`
  en cambio usa la constante `codDesarrollador` (fija, el logueado) -- de ahí el bug: no es que
  `EN_CURSO` ignore el concepto de filtro, es que lee la variable equivocada.
- `GET_ACTUAL_HORARIOS_DES` no devuelve `COD_DESARROLLADOR` en su `RETURNS` (ver
  `dependencias/webservices/GET_ACTUAL_HORARIOS_DES.md`) -- sólo lo recibe como parámetro de
  filtro. En la vista combinada ("todos"), el array que llena `window.tareasActivasLista` necesita
  saber a quién pertenece cada fila, tanto para si en el futuro se quiere distinguir visualmente
  cada tarjeta por dueño como -- más importante para este change -- para que el JS pueda contar
  cuántas tareas en curso tiene el desarrollador dueño de la tarjeta que se intenta iniciar/mover,
  sin ese dato la vista combinada no puede aplicar el límite por-desarrollador.
- `GET_ASIGNACION_DESARROLLADORES` (procedure separado, no tocado por este change) ya invoca
  internamente `GET_ACTUAL_HORARIOS_DES(:IN_COD_DESARROLLADOR)` con un `LEFT JOIN` (línea 271 de su
  DDL) -- ya convive con que ese parámetro pueda ser `NULL` en tiempo de ejecución cuando la vista es
  "todos" (aunque hoy, al ser `COD_DESARROLLADOR` obligatorio con comparación estricta
  `H.COD_DESARROLLADOR = :COD_DESARROLLADOR`, ese `LEFT JOIN` con `NULL` simplemente no matchea nada,
  no falla) -- volverlo nullable no es un patrón nuevo en este flujo, sólo lo completa.
- El límite (`cantidadTareasEnCursoPermitidas`) sólo tiene sentido evaluarlo contra las tareas en
  curso del desarrollador que efectivamente va a quedar como dueño de la tarea iniciada/movida. Tras
  este change, ese desarrollador es siempre el usuario logueado (`codDesarrollador`), porque
  `validacion-dueno-tarea` impide que cualquier otro inicie/mueva una tarea ajena -- un admin viendo
  el tablero de otro desarrollador no puede iniciarle una tarea a ese otro desarrollador, sólo mirar.

## Goals / Non-Goals

**Goals:**
- Corregir `EN_CURSO` para que respete `codDesarrolladorFiltro` (desarrollador puntual o "todos").
- Que el límite de tareas en curso se siga evaluando correctamente cuando `EN_CURSO` mezcla varios
  desarrolladores.
- Que ningún procedure de escritura de `misTareas` aplique un cambio sobre una tarea cuyo dueño real
  no coincide con quien lo invoca.

**Non-Goals:**
- No se rediseña la UI para mostrar visualmente de quién es cada tarjeta en la columna `EN_CURSO`
  combinada (fuera de alcance de la tarea 6142; el dato queda disponible en el payload para un
  change futuro). **Aclaración**: esto no incluye el fix de tasks.md 1.5 (avatar en blanco en
  tarjetas de descanso empujadas desde `GET_ACTUAL_HORARIOS_DES`) -- ese es un bug de datos
  faltantes (el avatar ya existía y debía mostrar el dueño, simplemente no tenía el nombre
  disponible), no una diferenciación visual nueva.
- No se toca `GET_ASIGNACION_DESARROLLADORES` -- su manejo de `IN_COD_DESARROLLADOR` opcional ya
  es correcto hoy.
- No se agrega ninguna validación de dueño en acciones distintas a
  iniciar/detener/mover/reordenar (archivar, mensajes, adjuntos quedan fuera, ver proposal.md).

## Decisions

### 1. `EN_CURSO` pasa a usar `codDesarrolladorFiltro`, no `codDesarrollador`
`recargarTareaEnCurso()` (línea 652) cambia su llamada a `GET_ACTUAL_HORARIOS_DES` de
`{ COD_DESARROLLADOR: codDesarrollador }` a `{ COD_DESARROLLADOR: codDesarrolladorFiltro }`. Es el
mismo patrón que ya usa `recargarTareas()` para el resto del tablero -- no se introduce ninguna
variable ni concepto nuevo, sólo se corrige cuál variable lee esta función puntual.

**Alternativa descartada**: agregar una variable nueva tipo `codDesarrolladorEnCurso` calculada
aparte. Se descarta porque `codDesarrolladorFiltro` ya modela exactamente "desarrollador vigente
según el modo de vista" y el resto del tablero ya confía en ella -- duplicar el concepto sólo
agregaría una segunda fuente de verdad que puede volver a desincronizarse (el bug original).

### 2. `GET_ACTUAL_HORARIOS_DES`: `COD_DESARROLLADOR` opcional + agrega columna `COD_DESARROLLADOR_TAREA` de salida
El `WHERE` pasa de `H.COD_DESARROLLADOR = :COD_DESARROLLADOR` a
`(:COD_DESARROLLADOR IS NULL OR H.COD_DESARROLLADOR = :COD_DESARROLLADOR)` (mismo patrón de parámetro
opcional usado en todo el resto de `GET_ASIGNACION_DESARROLLADORES`). El `RETURNS` agrega
`COD_DESARROLLADOR_TAREA INTEGER` (tomado de `H.COD_DESARROLLADOR`), necesario para que el JS pueda
saber, en la vista combinada, a qué desarrollador pertenece cada fila de `tareasActivasLista` -- sin
esa columna no hay forma de aplicar el límite por-desarrollador (Decisión 3) ni, a futuro, de
diferenciar visualmente las tarjetas por dueño.

**Nota (implementación)**: el nombre de columna se decidió `COD_DESARROLLADOR_TAREA` en vez de
`COD_DESARROLLADOR` (como se planteó originalmente en esta decisión) porque ese nombre ya lo usa el
parámetro de ENTRADA del mismo procedure -- Firebird no permite que un parámetro de entrada y una
columna de `RETURNS` compartan nombre en el mismo módulo PSQL. Confirmado con el desarrollador
durante la implementación; no cambia el resto de esta decisión.

**Alternativa descartada**: mantener `COD_DESARROLLADOR` obligatorio en el procedure y resolver
"todos" armando N llamadas (una por desarrollador visible) desde el JS. Se descarta por rendimiento
(N llamadas a un webservice por cada carga/refresco del tablero, contra un único procedure que ya
soporta el patrón `IS NULL OR` en el resto de sus filtros) y porque contradice la regla del repo de
no invocar el mismo webservice en loop.

### 3. El límite se evalúa filtrando `tareaActiva`/`window.tareasActivasLista` por `codDesarrollador` (el logueado)
`evaluarVisibilidadPanelReemplazo()` y el CASO 2 del `onEnd` de Sortable calculan `totalActivas`
como `tareaActiva.filter(t => t.COD_DESARROLLADOR_TAREA === codDesarrollador).length` en vez del
`.length` crudo de la lista completa (columna `COD_DESARROLLADOR_TAREA`, no `COD_DESARROLLADOR`
como se planteó originalmente acá -- ver Decisión 2, renombrada por colisión con el parámetro de
entrada del mismo procedure). Como sólo el propio dueño puede iniciar/mover una tarea (Decisión 4), el
desarrollador relevante para el límite es siempre el usuario logueado, nunca
`codDesarrolladorFiltro` -- de lo contrario, un admin viendo "todos" evaluaría el límite contra el
total combinado de varios desarrolladores, el bug original que este change corrige.

### 4. La validación de dueño vive en el procedure (`CAMBIAR_ESTADO_ASIGNACION` / `SET_ORDEN_KANBAN_ASIGNACION`), no sólo en el JS
La tarea 6142 deja abierto si conviene validar en el/los procedure(s) o en el JS. Se decide
validar en el procedure porque es el único punto que no se puede eludir invocando el webservice
directo (`WebserviceJKMT.Ejecutar` sin pasar por el JS del tablero) -- una validación sólo en el
cliente sería cosmética. El JS no agrega una verificación de dueño propia y duplicada antes de
invocar: simplemente interpreta el `RESULTADO`/`MENSAJE_ERROR` de error del procedure (contrato
estándar, ver `firebird-conventions`) en el callback de error ya existente de
`WebserviceJKMT.Ejecutar`, mostrando el `BSNotify` correspondiente y revirtiendo el cambio visual
optimista (recargando o restaurando la tarjeta a su posición/columna previa).

**Alternativa descartada como control ÚNICO**: validar sólo del lado JS (ocultando/deshabilitando el
drag de tarjetas ajenas). Se descarta como único mecanismo porque no protege contra una llamada
directa al webservice -- pero sí se agrega, además de la validación server-side (no en su lugar), un
chequeo de dueño en `onMove` de Sortable que cancela el drag y evita abrir `modal-iniciar`/
`modal-detener` sobre una tarea ajena al intentar iniciarla/detenerla (entrar o salir de `EN_CURSO`),
mostrando el mismo `BSNotify` de inmediato en vez de esperar el viaje al servidor. Agregado a pedido
del desarrollador durante la implementación de este change (ver
`misTareas/validacion-dueno-tarea` spec, requirement "Iniciar o detener una tarea ajena no abre el
modal correspondiente"). No aplica a mover entre otras columnas ni a reordenar dentro de `EN_CURSO`
-- esos casos no abren modal, ya quedan cubiertos por el rechazo server-side + `BSNotify` existente
de `persistirOrdenKanban`.

## Risks / Trade-offs

- **[Riesgo] `GET_ACTUAL_HORARIOS_DES` con `COD_DESARROLLADOR` opcional podría afectar a
  `abm/control_horarios_desarrolladores`**, el otro consumidor detectado con `JKMT_DONDE_SE_USA`
  (ver proposal.md - Impact, riesgo ALTO) → **Mitigación**: `control_horarios_desarrolladores` sigue
  enviando siempre un `COD_DESARROLLADOR` real (no se lo toca en este change); el nuevo branch
  `IS NULL` sólo se activa cuando el parámetro llega vacío, que hoy nunca ocurre desde ese
  formulario. Confirmar con el desarrollador antes de aplicar el script en `db-scripts/`.
- **[Riesgo] Agregar una columna a `GET_ACTUAL_HORARIOS_DES` es aditivo pero cualquier consumidor
  que arme su propio mapeo posicional de columnas (en vez de por nombre) podría romperse** →
  **Mitigación**: los dos consumidores detectados (`misTareas`, `control_horarios_desarrolladores`)
  usan `FuncionesGrillas.llenarGrilla`/acceso por nombre de campo sobre el JSON de respuesta, no
  posicional -- riesgo bajo en la práctica, pero queda anotado para que el desarrollador lo confirme
  al revisar el script.
- **[Trade-off] La validación de dueño en el procedure es la única fuente de verdad** -- un error de
  concurrencia real (dos pestañas del mismo usuario, o un cambio de dueño simultáneo desde otra
  sesión) se manifiesta como el mismo `BSNotify` genérico de "esta tarea no te pertenece", sin
  distinguir ese caso de un intento genuino de acceso indebido. Se acepta porque es el mismo
  compromiso que ya asumen otros flujos de este formulario (ej. `recargarTareas()` en el catch de
  `cambiarEstadoTarea()`).

## Migration Plan

1. Escribir los tres scripts de modificación de procedure en
   `db-scripts/misTareas/pendientes/` (uno por procedure, ver tasks.md) y esperar confirmación
   explícita del desarrollador antes de aplicarlos (`CLAUDE.md`, "Seguridad de datos").
2. Aplicar los tres scripts contra la base (orden indistinto entre sí, no tienen dependencias
   cruzadas).
3. Editar los `.js` de eventos afectados (no requiere tools MCP, son eventos ya existentes).
4. Compilar y previsualizar (`compilar_y_previsualizar`) y verificar `form.json`/`form.html` con
   lectura fresca antes de dar el change por listo para probar.

No aplica rollback automatizado -- si algún script de BD necesita revertirse, es un `CREATE OR ALTER
PROCEDURE` nuevo con la versión anterior, siguiendo el mismo flujo de `db-scripts/`.

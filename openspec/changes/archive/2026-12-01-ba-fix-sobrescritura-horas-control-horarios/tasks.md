## 1. Script de base de datos (1): EDITAR_HORARIO_MANUAL

- [x] 1.1 Escribir el script `CREATE OR ALTER PROCEDURE EDITAR_HORARIO_MANUAL` en
  `db-scripts/misTareas/pendientes/corregir-editar-horario-manual-insert.sql`, reemplazando el
  `UPDATE` por un `INSERT` nuevo según design.md - Decisions (misma firma de entrada/salida,
  `COD_HORARIOS_DESARROLLADORES` pasa a ser solo lectura, nuevo registro con `ES_EDITADO_MANUAL = 1`,
  `MOTIVO_EDICION_MANUAL` y `DURACION_ANTERIOR_MIN` calculados como hoy). Verificar leyendo el
  archivo generado y comparándolo contra el DDL actual (`extract_ddl` tipo `procedure`) para
  confirmar que solo cambia la sección `UPDATE ... WHERE COD_HORARIOS_DESARROLLADORES = ...` por el
  `INSERT`.
- [x] 1.2 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de
  ejecutarlo contra la base (regla de seguridad de datos del repo). Verificación: confirmación
  explícita registrada en la conversación con el desarrollador.
- [x] 1.3 Una vez confirmado, ejecutar el script (vía `query_database` si el agente puede, o pedirle
  al desarrollador que lo corra manualmente) y mover el archivo a
  `db-scripts/misTareas/aplicados/AAAAMMDD-corregir-editar-horario-manual-insert.sql` con el prefijo
  de fecha del día de aplicación. Verificar con `extract_ddl` tipo `procedure` sobre
  `EDITAR_HORARIO_MANUAL` que el cuerpo desplegado contiene el `INSERT` nuevo.

## 2. Fix del modal de edición manual (JS)

- [x] 2.1 Editar `170421183-FORM_SCRIPTS.js`: en `abrirModalEditarHorasManual`, eliminar la rama que
  reusa `historialHorariosActual` cacheado cuando la misma tarea ya está abierta, y siempre llamar a
  `GET_HORARIOS_ASIGNACION` antes de armar `tareaEditandoHorasManual` (ver design.md - Decisions,
  "El modal de edición siempre re-consulta el estado real..."). Es edición de un evento ya existente
  -- se edita directo el `.js`, no requiere tools MCP de estructura.
- [x] 2.2 Compilar y verificar: aunque sea edición de un evento ya existente, igual hace falta
  `compilar_y_previsualizar` tras el cambio (protocolo del repo). Confirmar `exitoso: true` y releer
  el `.js` resultante para confirmar que la rama de reuso de caché quedó eliminada.

## 3. Script de base de datos (2): GET_HORARIOS_ASIGNACION (orden)

- [x] 3.1 Escribir el script `CREATE OR ALTER PROCEDURE GET_HORARIOS_ASIGNACION` en
  `db-scripts/misTareas/pendientes/corregir-orden-get-horarios-asignacion.sql`, cambiando solo el
  `ORDER BY H.HORARIO_INICIO DESC` por `ORDER BY H.COD_HORARIOS_DESARROLLADORES DESC` (ver design.md
  - Decisions). Verificar leyendo el archivo generado y comparándolo contra el DDL actual
  (`extract_ddl` tipo `procedure`) para confirmar que es el único cambio (mismos parámetros, mismas
  columnas de `RETURNS`, mismo `SELECT`).
- [x] 3.2 Mostrarle el script al desarrollador y esperar su confirmación explícita antes de
  ejecutarlo contra la base. Verificación: confirmación explícita registrada en la conversación con
  el desarrollador.
- [x] 3.3 Una vez confirmado, ejecutar el script (vía `query_database` si el agente puede, o pedirle
  al desarrollador que lo corra manualmente) y mover el archivo a
  `db-scripts/misTareas/aplicados/AAAAMMDD-corregir-orden-get-horarios-asignacion.sql` con el
  prefijo de fecha del día de aplicación. Verificar con `extract_ddl` tipo `procedure` sobre
  `GET_HORARIOS_ASIGNACION` que el `ORDER BY` desplegado es el nuevo.

## 4. Validación funcional en la instancia de desarrollo (1)

- [x] 4.1 Editar manualmente las horas de una tarea de prueba una vez y verificar (vía
  `query_database` sobre `HORARIOS_DESARROLLADORES` filtrando por `COD_ASIGNACION_JK3`) que se
  insertó un registro nuevo con `ES_EDITADO_MANUAL = 1` y que el/los registro(s) preexistente(s) de
  esa tarea no cambiaron.
- [x] 4.2 Repetir la edición manual una segunda vez sobre la misma tarea (reabriendo el modal) y
  verificar que se insertó OTRO registro adicional (no se reemplazó el insertado en 4.1) y que
  `DURACION_ANTERIOR_MIN` de esta segunda edición corresponde a la duración del registro insertado
  por la primera edición (no a la de un registro anterior).
- [x] 4.3 Sobre una tarea con un registro de fichada automática preexistente (`ES_EDITADO_MANUAL =
  0`), editar manualmente sus horas y verificar que ese registro original permanece intacto y se
  agrega uno nuevo con el valor editado.
- [x] 4.4 Abrir el panel "Control de horarios" (`visorHistorial()`) de una tarea con ediciones
  manuales encadenadas y confirmar visualmente que aparecen todos los cards (el original/los
  previos + cada edición), en orden de creación real (el más reciente primero), cada uno con su
  propio "antes -> después" cuando corresponda, sin que ninguno desaparezca.
- [x] 4.5 Con el detalle de una tarea ya abierto, pausarla o reanudarla (sin cerrar/reabrir el
  detalle) y luego editar manualmente sus horas sin recargar la página -- verificar (vía
  `query_database`) que el registro insertado por la edición toma como base el registro creado por
  pausar/reanudar (no uno anterior), y que en el panel aparece primero en el historial (ordenado por
  `COD_HORARIOS_DESARROLLADORES` descendente, no por `HORARIO_INICIO`).

## 5. Permitir bajar el total por debajo de lo acumulado (duración negativa)

- [x] 5.1 Editar `btn_guardar_horas_manual_CLICK.js`: eliminar el bloqueo
  `if (nuevaDuracionRegistroMin < 0) { BSNotify(...); return; }` -- un resultado negativo deja de ser
  un error, es el caso válido de "bajar el total por debajo de lo ya acumulado" (ver design.md -
  Decisions). Es edición de un evento ya existente.
- [x] 5.2 Escribir el script `CREATE OR ALTER PROCEDURE GET_HORARIOS_ASIGNACION` (tercero) en
  `db-scripts/misTareas/pendientes/corregir-formato-negativo-horas-trabajadas.sql`, partiendo del
  cuerpo ya aplicado (con el `ORDER BY` de la sección 3) y corrigiendo únicamente la expresión de
  `HORAS_TRABAJADAS` para que un `DATEDIFF` negativo se formatee legible (signo aparte + valor
  absoluto, ej. `-2:10`) en vez de roto (`-2:-10`). Verificar comparando contra el DDL actual.
- [x] 5.3 Editar `170421183-FORM_SCRIPTS.js`: corregir `duracionAnteriorFormateada` (dentro de
  `visorHistorial()`) con el mismo criterio (signo aparte + valor absoluto) para que
  `DURACION_ANTERIOR_MIN` negativo también se muestre legible en el "antes -> después".
- [x] 5.4 Compilar y verificar (protocolo del repo): `compilar_y_previsualizar`, confirmar
  `exitoso: true` y releer ambos `.js` para confirmar los cambios de 5.1 y 5.3.
- [x] 5.5 Mostrarle el script de 5.2 al desarrollador y esperar su confirmación explícita antes de
  ejecutarlo contra la base.
- [x] 5.6 Una vez confirmado, ejecutar el script y moverlo a
  `db-scripts/misTareas/aplicados/AAAAMMDD-corregir-formato-negativo-horas-trabajadas.sql` con el
  prefijo de fecha de aplicación. Verificar con `extract_ddl` que el formato nuevo quedó desplegado.
- [x] 5.7 CORRECCIÓN sobre 5.6: el script de 5.2/5.6 usaba `ABS()`, que en esta instancia de
  Firebird promueve el entero de `DATEDIFF` a `DOUBLE PRECISION` y rompe el `VARCHAR(10)`
  ("arithmetic exception, numeric overflow, or string truncation") incluso para duraciones chicas
  -- confirmado al reproducirse con la tarea 6255 real. Reemplazado por
  `db-scripts/misTareas/aplicados/AAAAMMDD-corregir-formato-negativo-horas-trabajadas-sin-abs.sql`,
  que usa `CASE WHEN dif < 0 THEN -dif ELSE dif END` (preserva el tipo entero) en vez de `ABS()`.
  Mostrado al desarrollador, confirmado, ejecutado y verificado con `extract_ddl` contra datos
  reales (valores chicos, grandes y negativos). El script roto de 5.6 se deja en `aplicados/` igual
  (es el registro de lo que efectivamente se corrió, con una nota aclarando que fue reemplazado el
  mismo día).
- [x] 5.8 CORRECCIÓN DE FONDO sobre 5.1: `totalOtrosRegistrosMin` (en
  `continuarAbrirModalEditarHorasManual`, `170421183-FORM_SCRIPTS.js`) excluía la duración del
  registro más reciente de la base de cálculo -- correcto bajo el viejo `UPDATE` (ese registro iba a
  ser reemplazado), pero incorrecto bajo el `INSERT` nuevo (ese registro NUNCA se reemplaza, sigue
  sumando para siempre). Confirmado con datos reales (tarea `COD_ASIGNACION_JK3 = 6256`): cada
  edición sucesiva arrastraba un error acumulado igual a la duración del registro anterior,
  resultando en "puso 10hs y el total quedó en 6hs" tras varias ediciones encadenadas. Renombrado a
  `totalExistenteMin` (= suma de TODOS los registros existentes, sin excluir ninguno) en
  `170421183-FORM_SCRIPTS.js` y `170421183-170772734-btn_guardar_horas_manual_CLICK.js`. También se
  corrigió `aMin()` (mismo archivo): no interpretaba el signo negativo de un string `"H:MM"`
  correctamente (`"-2:10"` parseaba como `-110` en vez de `-130`). Compilado y verificado en frío.

## 6. Validación funcional en la instancia de desarrollo (2)

- [x] 6.1 Sobre una tarea con registros previos que sumen un total conocido (ej. 5hs), bajar el
  total ingresado por debajo de esa suma (ej. 2hs) con un motivo, y verificar (vía `query_database`)
  que se insertó un registro nuevo con duración NEGATIVA (`HORARIO_FIN` anterior a `HORARIO_INICIO`)
  y que el total agregado de la tarea (suma de todos los registros) coincide con el valor ingresado.
- [x] 6.2 Confirmar visualmente que el kanban y "Horas sobre estimado" del detalle de la tarea
  reflejan el nuevo total (el valor ingresado), no el anterior.
- [x] 6.3 Confirmar visualmente que la card del historial correspondiente al registro negativo
  muestra su duración de forma legible (ej. `-3:00`), no como texto roto.

## 7. Testing automatizado (Playwright)

- [x] 7.1 Actualizar `playwright/specs/misTareas.spec.js` agregando un caso que edite manualmente las
  horas de una tarea dos veces seguidas y verifique que el panel de historial termina mostrando dos
  cards de edición manual (uno por cada guardado), en vez de uno solo.
- [x] 7.2 Agregar un caso que edite manualmente las horas de una tarea con al menos un registro de
  fichada automática previo y verifique que el historial sigue mostrando ese registro original
  (sin `ES_EDITADO_MANUAL`) además del nuevo card editado.
- [x] 7.3 Agregar un caso que, con el detalle de la tarea abierto, pause o reanude la tarea y luego
  edite manualmente las horas sin recargar la página, verificando que el nuevo card de edición
  manual aparece primero en el historial (antes que el card creado por pausar/reanudar).
- [x] 7.4 Agregar un caso que baje el total de una tarea con registros previos por debajo de la suma
  de esos registros, verificando que se invoca `EDITAR_HORARIO_MANUAL` (no se bloquea con el warning
  viejo) y que el historial muestra la card nueva con duración negativa formateada de forma legible.
  Los 4 casos (7.1-7.4) se corrieron con el toolchain externo (`playwright/README.md`, acotado a
  `specs/misTareas.spec.js` vía `--grep`, no la suite completa) y pasan.

## 8. Testing con Claude in Chrome

(No aplica -- los casos de este change ya quedan cubiertos por la validación funcional directa
contra la base (secciones 4 y 6) y por los specs de Playwright (sección 7); no hay necesidad de una
exploración interactiva adicional para fijar comportamiento antes de versionarlo.)

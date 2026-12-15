## 1. Scripts de base de datos (pendientes de confirmación del desarrollador)

- [x] 1.1 Escribir `db-scripts/misTareas/pendientes/get_actual_horarios_des_desarrollador_opcional.sql`
      con el `CREATE OR ALTER PROCEDURE GET_ACTUAL_HORARIOS_DES` que (a) vuelve `COD_DESARROLLADOR`
      opcional con el patrón `(:COD_DESARROLLADOR IS NULL OR H.COD_DESARROLLADOR = :COD_DESARROLLADOR)`
      y (b) agrega `COD_DESARROLLADOR INTEGER` al `RETURNS` (tomado de `H.COD_DESARROLLADOR`), ver
      design.md - Decisión 2. Verificar completitud leyendo el script y confirmando que conserva sin
      cambios el resto de columnas/orden del `RETURNS` existente (ver
      `dependencias/webservices/GET_ACTUAL_HORARIOS_DES.md` para el DDL actual).
- [x] 1.2 Escribir `db-scripts/misTareas/pendientes/cambiar_estado_asignacion_valida_dueno.sql` con el
      `CREATE OR ALTER PROCEDURE CAMBIAR_ESTADO_ASIGNACION` agregando la validación de que
      `P_COD_DESARROLLADOR` coincide con `ASIGNACION_JK3.COD_DESARROLLADOR` de la fila
      `P_COD_ASIGNACION_JK3`, devolviendo `RESULTADO = 0` / `MENSAJE_ERROR` descriptivo (ej. "La
      tarea no pertenece al desarrollador") sin aplicar el cambio de estado cuando no coincide (ver
      `misTareas/validacion-dueno-tarea` spec, contrato `RESULTADO`/`MENSAJE_ERROR` de
      `firebird-conventions`). Verificar que el resto de la lógica del procedure (firma, columnas de
      salida) queda sin cambios.
- [x] 1.3 Escribir `db-scripts/misTareas/pendientes/set_orden_kanban_asignacion_valida_dueno.sql` con
      el `CREATE OR ALTER PROCEDURE SET_ORDEN_KANBAN_ASIGNACION` agregando la misma validación de
      dueño (comparar `P_COD_DESARROLLADOR` contra `V_COD_DESARROLLADOR_TAREA`, que el procedure ya
      consulta de `ASIGNACION_JK3`), devolviendo el mismo contrato de error sin aplicar el cambio de
      orden/columna cuando no coincide. Verificar que la lógica de reordenamiento existente queda sin
      cambios para el caso del propio dueño.
- [x] 1.4 Mostrarle los tres scripts al desarrollador como texto y esperar su confirmación explícita
      antes de aplicarlos (`CLAUDE.md`, "Seguridad de datos"). Si el agente puede ejecutarlos (vía
      `query_database`), aplicarlos recién tras la confirmación y mover cada archivo a
      `db-scripts/misTareas/aplicados/<AAAAMMDD>-<nombre>.sql`. Si no puede, esperar a que el
      desarrollador confirme que los aplicó manualmente antes de mover los archivos.
- [x] 1.5 Bug detectado por el desarrollador durante la prueba de este change (probablemente
      preexistente, no introducido acá, pero sobre el mismo procedure ya tocado en 1.1): una tarea de
      descanso activa que `recargarTareas()` empuja a `listaGeneral` directo desde la fila cruda de
      `GET_ACTUAL_HORARIOS_DES` (porque no aparece en `GET_ASIGNACION_DESARROLLADORES`, ej. su
      `FECHA_HORA_CREA` cae fuera del rango de fechas del filtro vigente) no trae nombre de
      desarrollador -- sólo `COD_DESARROLLADOR_TAREA` -- así que el avatar de `construirTarea()`
      (que lee `tarea.DESARROLLADOR_ACTUAL`) queda en blanco/"Sin asignar". Escribir
      `db-scripts/misTareas/pendientes/get_actual_horarios_des_desarrollador_actual.sql` agregando
      `DESARROLLADOR_ACTUAL VARCHAR(50)` al `RETURNS` de `GET_ACTUAL_HORARIOS_DES` (join a
      `DESARROLLADORES` por `H.COD_DESARROLLADOR`, mismo nombre de columna que ya usa
      `GET_ASIGNACION_DESARROLLADORES` para su propio `DESARROLLADOR_ACTUAL`, así el JS no necesita
      ningún mapeo adicional). No es la diferenciación visual por dueño que design.md dejó como
      Non-Goal -- es sólo completar un dato que hoy falta y deja el avatar roto, no agregar ninguna
      distinción visual nueva por desarrollador.
- [x] 1.6 Mostrarle este cuarto script al desarrollador como texto y esperar su confirmación
      explícita antes de aplicarlo (mismo protocolo que 1.4, por separado -- la confirmación de los
      tres scripts anteriores no cubre este). Aplicarlo (o esperar confirmación de aplicación manual)
      y mover a `aplicados/` con prefijo de fecha, igual que 1.4.

## 2. `EN_CURSO` respeta el filtro de desarrollador del admin

- [x] 2.1 En `eventos/170421183-FORM_SCRIPTS.js`, editar `recargarTareaEnCurso()` (línea ~652) para
      invocar `GET_ACTUAL_HORARIOS_DES` con `{ COD_DESARROLLADOR: codDesarrolladorFiltro }` en vez de
      `{ COD_DESARROLLADOR: codDesarrollador }` (ver design.md - Decisión 1). Verificar releyendo el
      archivo que la única referencia a `codDesarrollador` fijo dentro de esa función fue reemplazada.
- [x] 2.2 Decisión final (tras dos idas y vueltas con el desarrollador durante la implementación,
      ver `misTareas/filtro-desarrollador-admin` spec): la vista combinada ("todos") **no** filtra
      tareas de descanso -- muestra `ES_DESCANSO = 1` de cualquier desarrollador igual que
      `ES_DESCANSO = 0`, sin distinción. `recargarTareaEnCurso()` no necesita ningún filtro extra
      sobre la respuesta de `GET_ACTUAL_HORARIOS_DES` más allá del cambio de parámetro de 2.1 --
      verificado que no quedó ningún filtro por `ES_DESCANSO` en esa función.

## 3. Límite de tareas en curso por desarrollador dueño

- [x] 3.1 En `eventos/170421183-FORM_SCRIPTS.js`, editar `evaluarVisibilidadPanelReemplazo()`
      (línea ~637) para calcular `totalActivas` filtrando `window.tareasActivasLista` por
      `COD_DESARROLLADOR_TAREA === codDesarrollador` antes de contar, en vez de usar `.length` sobre
      la lista completa (ver design.md - Decisión 3; nombre de columna `COD_DESARROLLADOR_TAREA` en
      vez de `COD_DESARROLLADOR` por la colisión de nombre con el parámetro de entrada de
      `GET_ACTUAL_HORARIOS_DES`, ver `db-scripts/misTareas/aplicados/20260924-get_actual_horarios_des_desarrollador_opcional.sql`).
- [x] 3.2 En el mismo archivo, aplicar el mismo filtro por `codDesarrollador` al cálculo de
      `totalActivas` dentro del CASO 2 del `onEnd` de Sortable (línea ~1095, arrastrar hacia
      `EN_CURSO`) y en el bloque equivalente de `onMove` (línea ~980, marca `requiereReemplazo`).
      Verificar que ambos puntos usan la misma lógica de filtrado que 3.1 (mismo criterio, sin
      duplicar una variante distinta).

## 4. Manejo del rechazo por no-dueño en el tablero

- [x] 4.1 En `cambiarEstadoTarea()` (línea ~676), mostrar un `BSNotify` de error específico cuando el
      `MENSAJE_ERROR` indica que la tarea no pertenece al desarrollador (distinguible del mensaje
      genérico "No se pudo actualizar el estado de la tarea." ya existente), y llamar a
      `recargarTareas()` para revertir cualquier cambio visual optimista. Implementado en el
      callback de ÉXITO (`completado`) de `WebserviceJKMT.Ejecutar`, no en el de error: el
      procedure hace `SUSPEND` con `RESULTADO = 0` en la fila devuelta (no lanza una excepción HTTP),
      así que el rechazo por no-dueño llega como una respuesta exitosa con datos -- el callback de
      `error` de `WebserviceJKMT.Ejecutar` es sólo para errores de red/HTTP (ver
      `skills/api/api-webservices.md`), nunca ve este caso.
- [x] 4.2 Ubicar la función que invoca `SET_ORDEN_KANBAN_ASIGNACION` (`persistirOrdenKanban`, usada
      en los tres casos del `onEnd` de Sortable) y aplicar el mismo manejo: `BSNotify` de error
      específico + reversión visual (recarga o restauración de la tarjeta a su columna/posición
      previa) cuando el procedure rechaza por no-dueño.
- [x] 4.4 Agregado a pedido del desarrollador durante la implementación (ver design.md - Decisión 4,
      alternativa antes descartada como control único, ahora sumada además de la validación
      server-side): en `onMove` de Sortable, cuando el movimiento cruza el límite de `EN_CURSO` (uno
      de los dos estados, origen o destino, es `EN_CURSO` y el otro no -- ni reorden dentro de
      `EN_CURSO` ni movimiento entre otras columnas), si el `COD_DESARROLLADOR` real de la tarea
      arrastrada (`window.tareasMap[id].COD_DESARROLLADOR`, con fallback a `.COD_DESARROLLADOR_TAREA`
      para tareas de descanso que sólo vienen de `GET_ACTUAL_HORARIOS_DES`) no coincide con
      `codDesarrollador`, cancelar el drag (`return false`, dataset `noEsDuenoBloqueado`) para no
      llegar a abrir `modal-iniciar`/`modal-detener`. En `onEnd`, rama `sourceStatus === targetStatus`,
      mostrar el mismo `BSNotify` de inmediato (sin esperar respuesta del servidor) cuando ese dataset
      está marcado, igual patrón que `descansoBloqueado` (ver
      `misTareas/validacion-dueno-tarea` spec, requirement "Iniciar o detener una tarea ajena no abre
      el modal correspondiente").
- [x] 4.3 Verificar manualmente (ver sección 6) que, en un intento de mover/iniciar/detener una tarea
      ajena, la tarjeta no queda visualmente movida ni en un estado intermedio tras el rechazo, y que
      además no llega a abrirse ningún modal (4.4). Confirmado explícitamente por el desarrollador.

## 5. Compilación y verificación

- [x] 5.1 Llamar a `compilar_y_previsualizar` sobre `170421183-misTareas` y esperar `exitoso: true`
      antes de continuar.
- [x] 5.2 Con lectura fresca de `form.html`/`form.json` (buscar los IDs puntuales tocados, no
      `obtener_estado_formulario` completo), confirmar que no se rompió ningún control existente --
      este change no modifica controles ni columnas de grilla, así que el chequeo es de que el
      formulario sigue compilando limpio, no de estructura nueva.

## 6. Testing

### Testing automatizado (Playwright)
- [x] 6.1 Actualizar o crear `playwright/specs/misTareas.spec.js` cubriendo: (a) admin selecciona un
      desarrollador puntual y `EN_CURSO` muestra sólo sus tareas; (b) admin deja el filtro vacío y
      `EN_CURSO` muestra tareas de varios desarrolladores; (c) un desarrollador en su límite de
      tareas en curso sigue bloqueado tanto en su vista propia como en la vista combinada del admin;
      (d) un desarrollador por debajo del límite no es bloqueado por tareas en curso de otros
      desarrolladores visibles en la vista combinada.

### Verificación manual
- [x] 6.2 Con dos usuarios reales (uno admin, uno desarrollador con tareas propias en curso),
      confirmar en el navegador que el admin no puede iniciar/detener/mover una tarea ajena desde la
      vista combinada o filtrada (aparece el `BSNotify` de error, sin cambio en BD) -- requiere
      confirmación explícita del desarrollador (captura o descripción de lo visto), ya que implica
      credenciales/sesiones de dos usuarios reales que Playwright no reproduce fácilmente en este
      spec. Confirmado explícitamente por el desarrollador.

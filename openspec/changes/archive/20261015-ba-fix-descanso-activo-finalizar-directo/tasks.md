## 1. Revertir el selector de CASO 3 en FORM_SCRIPTS.js (Etapa 2 -- ya aplicado)

- [x] 1.1 En `JK3-ADA/Forms/170421183-misTareas/eventos/170421183-FORM_SCRIPTS.js`, bloque "CASO 3:
      MOVIMIENTO ENTRE OTRAS COLUMNAS" (`onEnd`, dentro del `if (forzarFinalizar)`), revertir al
      estado anterior a la Etapa 1 de este change: quitar el cálculo de `hayDescansoActivo` y dejar
      `requiereSeleccionDescanso = false;` fijo e incondicional.
- [x] 1.2 Revertir el bloque condicional que muestra/puebla el selector a su forma original
      incondicional: `$("#CONTROL_FORM_17042416").parent().hide();
      FuncionesGrillas.limpiarGrilla('grillaselectasig'); $("#txtcodasignacionjk3").val('');
      $("#txtAsignacion").val('');` sin ninguna rama `if`.

## 2. ALTER PROCEDURE SET_TAREA_HORARIOS_DESA

- [x] 2.1 Escribir el script `ALTER PROCEDURE SET_TAREA_HORARIOS_DESA` en
      `db-scripts/misTareas/pendientes/` agregando el parámetro `IN_PRESERVAR_DESCANSO_ACTIVO
      SMALLINT = 0` (último de la lista, con default para no romper callers existentes) y envolviendo
      el bloque `SELECT A.ES_DESCANSO ... INTO :TAREA_DESCANSO_ACTIVA` + `IF(COALESCE
      (:TAREA_DESCANSO_ACTIVA, 0) = 1) THEN BEGIN UPDATE HORARIOS_DESARROLLADORES ... HORARIO_FIN =
      current_timestamp ... END` en `IF (COALESCE(:IN_PRESERVAR_DESCANSO_ACTIVO, 0) = 0) THEN BEGIN
      ... END`. Sin ningún otro cambio al resto del procedure (ver design.md, Decisión 1).
- [x] 2.2 Mostrarle el script completo al desarrollador y esperar confirmación explícita antes de
      ejecutarlo (regla dura de `CLAUDE.md`/`db-scripts/README.md` -- ninguna aprobación previa del
      change en general cuenta como confirmación de este script puntual).
- [x] 2.3 Tras la confirmación, ejecutar el script (vía `query_database` si está disponible) y mover
      el archivo a `db-scripts/misTareas/aplicados/` con prefijo de fecha `AAAAMMDD-`. Si no se puede
      ejecutar directo, pedirle al desarrollador que lo corra manualmente y mover el archivo recién
      cuando confirme que lo aplicó.

## 3. Pasar el parámetro desde los dos callers JS

- [x] 3.1 En `eventos/170421183-17042411-CONTROL_FORM_17042411_CLICK.js`, rama `modoFinalizarDirecto`
      (línea ~60-69, llamado a `SET_TAREA_HORARIOS_DESA`), agregar
      `IN_PRESERVAR_DESCANSO_ACTIVO: 1` al payload.
- [x] 3.2 En `eventos/170421183-17042406-CONTROL_FORM_17042406_CLICK.js` (línea ~51-61, llamado a
      `SET_TAREA_HORARIOS_DESA` de "Iniciar tarea"), agregar `IN_PRESERVAR_DESCANSO_ACTIVO: 0`
      explícito al payload -- sin cambio de comportamiento, solo deja de depender del default del
      procedure.

## 4. Compilación

- [x] 4.1 Ejecutar `compilar_y_previsualizar` sobre el formulario `170421183-misTareas` y esperar
      `exitoso: true` (obligatorio aunque los cambios sean edición directa de eventos `.js` ya
      existentes).
- [x] 4.2 Releer en frío (nueva lectura, no el estado previo a la compilación) los tres `.js`
      tocados (`FORM_SCRIPTS.js`, `CONTROL_FORM_17042411_CLICK.js`,
      `CONTROL_FORM_17042406_CLICK.js`) para confirmar que las tasks 1 y 3 quedaron persistidas.

## 5. Testing automatizado (Playwright)

- [x] 5.1 En `playwright/specs/misTareas.spec.js`, reemplazar el test "arrastrar una tarea ajena a
      EN_CURSO directo a columna terminal con un descanso activo exige elegir tarea de reemplazo
      antes de confirmar" (Etapa 1, obsoleto) por uno que: con una tarea de descanso activa en
      `EN_CURSO`, capture su `HORARIO_INICIO` actual (vía `tareaActiva`/`tareasMap`), arrastre otra
      tarea ajena directo a "Finaliza desarrollo", confirme "Finalizar", y verifique que (a) el
      selector "Motivo de pausa" nunca se mostró, (b) `SET_TAREA_HORARIOS_DESA` se invocó con
      `IN_PRESERVAR_DESCANSO_ACTIVO: 1`, (c) `SET_DESCANSO_HORARIOS_DESA` no insertó
      `COD_ASIGNACION_JK3_PAUSA`, y (d) tras recargar, la misma tarea de descanso sigue activa con el
      mismo `HORARIO_INICIO` capturado al principio -- cubre "El descanso activo nunca se cierra como
      efecto colateral...".
- [x] 5.2 Reemplazar el test "confirmar Finalizar en modoFinalizarDirecto con una tarea de reemplazo
      elegida..." (Etapa 1, obsoleto -- ya no hay ninguna tarea de reemplazo que elegir) por un caso
      de control que cubra "Iniciar tarea" (CASO 2) con un descanso activo: iniciar una tarea desde
      "Por iniciar" mientras hay un descanso activo y verificar que ese descanso SÍ se cierra
      (`HORARIO_FIN` distinto de `NULL` / deja de aparecer como activo) -- cubre el escenario de
      regresión "'Iniciar tarea' sigue cerrando el descanso activo".
- [x] 5.3 Reemplazar el caso de control "arrastrar una tarea ajena a EN_CURSO directo a columna
      terminal sin ningún descanso activo no muestra el selector" (ya no vigente -- el requirement que
      cubría cambió, ver sección 6) por el nuevo escenario de spec.md: sin ninguna tarea de descanso
      activa, el selector SÍ se muestra y es obligatorio.

## 6. Fallback: selector obligatorio cuando no hay descanso activo (Etapa 3 -- pendiente de implementar)

- [x] 6.1 En `FORM_SCRIPTS.js`, bloque CASO 3 (mismo lugar revertido en la sección 1), reintroducir el
      cálculo de `hayDescansoActivo` -- recorrer las tareas activas ya cargadas en `window.tareasMap`
      buscando alguna con `ES_DESCANSO` verdadero en `EN_CURSO` (mismo patrón ya usado en líneas
      514/897 de este archivo, no un query nuevo) -- y setear `requiereSeleccionDescanso =
      !hayDescansoActivo;` en vez del valor fijo `false` (Decisión 4 de `design.md`).
- [x] 6.2 Condicionar el bloque de ocultar/limpiar el selector a `hayDescansoActivo`: si es `true`,
      mantener el bloque actual (ocultar `CONTROL_FORM_17042416`, limpiar `grillaselectasig`, limpiar
      `#txtcodasignacionjk3`/`#txtAsignacion`); si es `false`, mostrar `CONTROL_FORM_17042416` y
      poblar `grillaselectasig` igual que ya lo hace CASO 1 para su propio selector (reusar esa misma
      lógica, no duplicarla si ya está en una función compartida).
- [x] 6.3 Verificar que `CONTROL_FORM_17042411_CLICK.js` no necesita cambios: ya usa
      `requiereSeleccionDescanso` de forma genérica tanto para la validación ("Debes seleccionar un
      motivo de descanso") como para agregar `COD_ASIGNACION_JK3_PAUSA` al payload de
      `SET_DESCANSO_HORARIOS_DESA` -- solo confirmar con una lectura fresca tras compilar que ese
      comportamiento ya cubre el caso anómalo sin tocar el archivo.
- [x] 6.4 Ejecutar `compilar_y_previsualizar` sobre `170421183-misTareas` y esperar `exitoso: true`;
      releer en frío `FORM_SCRIPTS.js` para confirmar que 6.1/6.2 quedaron persistidos.
- [x] 6.5 En `playwright/specs/misTareas.spec.js`, agregar el caso de la task 5.3: sin ninguna tarea
      `ES_DESCANSO` activa en `EN_CURSO`, arrastrar otra tarea directo a "Finaliza desarrollo" debe
      mostrar el selector "Motivo de pausa", bloquear "Finalizar" sin selección, y al elegir una
      tarea y confirmar, dejar esa tarea como descanso activo (`SET_DESCANSO_HORARIOS_DESA` invocado
      con `COD_ASIGNACION_JK3_PAUSA` igual a la elegida).

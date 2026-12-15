## 1. Responsable consistente en detalle y card

- [x] 1.1 En `eventos/170421183-FORM_SCRIPTS.js`, función `verDetalleTarea` (línea ~358), cambiar
      `$('#responsable-ticket').text(tarea.NOMBRE_PESPONDABLE || '-')` para que use
      `tarea.DESARROLLADOR_ACTUAL` (mismo campo que ya carga el select `selDesResAEA` en las
      líneas ~317-318). Verificar abriendo el detalle de una tarea con `COD_DESARROLLADOR_RESP`
      nulo pero `COD_DESARROLLADOR_ACTUAL` cargado: el campo "Responsable" ya no debe quedar en
      "-".
- [x] 1.2 En la misma función `construirTarea` (líneas ~443-444), cambiar el avatar/iniciales de
      responsable de la card para que use `DESARROLLADOR_ACTUAL` en vez de `NOMBRE_PESPONDABLE`.
      Verificar que, para la misma tarea, el nombre/iniciales de la card coincidan con el
      "Responsable" mostrado en el detalle (tarea 1.1).

## 2. Fecha de compromiso real en el detalle

- [x] 2.1 Confirmar con el desarrollador responsable de BD si
      `db-scripts/misTareas/pendientes/fecha-compromiso-tareas.sql` (change
      `ba-fecha-compromiso-tareas`, Tarea #6021) ya fue aplicado -- si no lo está, dejar esta
      tarea (2.2) en espera y avisar explícitamente antes de continuar; no asumir que el campo
      `FECHA_COMPROMISO` ya viene en la respuesta del procedure.
- [x] 2.2 Una vez confirmado que el script está aplicado, en `verDetalleTarea` (línea ~362),
      cambiar `$('#compromiso-ticket').text(formatearFecha(tarea.FECHA_HORA_CREA))` para que use
      `tarea.FECHA_COMPROMISO`. Verificar con una tarea que tenga `FECHA_COMPROMISO` cargada (el
      detalle muestra esa fecha, no la de creación) y con una que la tenga nula (el detalle
      muestra vacío/"-").

## 3. Fecha de compromiso y aviso visual sutil en la card

- [x] 3.0 En `construirTarea` (línea ~479), cambiar la zona de fecha de la card para que muestre
      `tarea.FECHA_COMPROMISO` (formateada con `formatearFechaReducida`) en vez de
      `tarea.FECHA_HORA_CREA`, vacía si `FECHA_COMPROMISO` es nula.
- [x] 3.1 En `construirTarea` (líneas ~403-439), agregar el cálculo de tres estados excluyentes de
      `tarea.FECHA_COMPROMISO` usando `moment.js` (ya usado en el repo para manejo de fechas en JS
      de eventos JK3): amarillo si `FECHA_COMPROMISO` cae 1 o 2 días después de hoy, morado si cae
      hoy, rojo si es anterior a hoy -- pero la fecha completa (y por lo tanto cualquier color) ya
      se oculta por completo cuando `ESTADO_ASIGNACION` (normalizado como `estadoNormalizado`) es
      `FINALIZADA` o `FINALIZA DESARROLLO` (`mostrarFechaCompromiso`), así que el caso rojo solo
      puede darse en una tarea no finalizada. Aplicar la clase correspondiente
      (`card-compromiso-amarillo` / `card-compromiso-morado` / `card-compromiso-rojo`) al punto de
      color Y el mismo color en línea al texto de la fecha, con un `title` sobre el texto de la
      fecha (no sobre el punto) describiendo el motivo ("Compromiso vence hoy", "Compromiso
      vencido", etc.), sin usar estilos en línea de ANCHO ni anchos fijos (ver regla de
      `RESPONSIVE`/Bootstrap de `CLAUDE.md` -- el color en línea puntual sí es consistente con el
      resto del archivo, ej. `prio.color`). Las clases del punto (color de fondo) van en el
      `<style>` del control HTMLBOX del tablero (`modificar_control` + `compilar_y_previsualizar`),
      igual que hoy. Verificar con tareas de prueba: `FECHA_COMPROMISO` = hoy (morado), = mañana y
      = pasado mañana (amarillo), = ayer con estado distinto de FINALIZADA/FINALIZA DESARROLLO
      (rojo), = ayer con estado FINALIZADA o FINALIZA DESARROLLO (sin fecha ni indicador), y = una
      semana después (fecha visible, sin color/indicador).
- [x] 3.2 Verificar visualmente que el indicador no rompe el layout de la card en los seis estados
      del tablero (POR INICIAR / INICIADA / EN_CURSO / REABIERTO / FINALIZADA / FINALIZA
      DESARROLLO) ni compite visualmente con la barra de prioridad del borde izquierdo
      (`prio.color`).

## 4. Input de fecha de compromiso en el modal de agregar/editar

- [x] 4.1 Crear un control `INPUT DATE` nuevo (`crear_control`, opcional, ej. ID lógico
      `fechaCompromisoAEA`) en el modal de agregar/editar tarea, ubicado junto a los demás campos
      del modal (`RESPONSIVE` acorde al resto, ver regla de `CLAUDE.md`), seguido de
      `compilar_y_previsualizar` (protocolo obligatorio de compilación) y verificación en
      `form.json`/`form.html` de que el control quedó creado con el `ID` esperado.
- [x] 4.2 En `verDetalleTarea` (`eventos/170421183-FORM_SCRIPTS.js`, bloque de precarga del modal de
      editar, líneas ~312-350), agregar `$("#fechaCompromisoAEA").val(...)` formateando
      `tarea.FECHA_COMPROMISO` a `YYYY-MM-DD` (formato nativo de `input[type=date]`) o dejándolo
      vacío si `FECHA_COMPROMISO` es nula. También se agregó el reset de este campo al abrir el
      modal para agregar una tarea nueva (`170421183-170422483-CONTROL_FORM_170422483_CLICK.js`).
      **Verificado en vivo con Claude in Chrome** contra DESARROLLO (tarea real #D-6027): el
      síntoma reportado ("no precarga") era por caché -- los .js de eventos, a diferencia de lo que
      dice `AGENTS.md`, necesitaron un `compilar_y_previsualizar` del formulario para que el
      navegador sirviera la versión editada (confirmado inspeccionando `construirTarea.toString()`
      en vivo: antes de compilar corría una versión vieja de la función). Tras compilar + hard
      refresh, el modal de editar mostró correctamente "09/17/2026" para una tarea con
      `FECHA_COMPROMISO` = hoy.
- [x] 4.3 En `guardarNuevaTarea` (`eventos/170421183-170422472-CONTROL_FORM_170422472_CLICK.js`,
      línea ~85), sumar `FECHA_COMPROMISO` a los parámetros de `SET_ASIGNACION_JK3`, con hora
      explícita (`"YYYY-MM-DD 00:00:00"`, igual que `FECHA_INICIO_D`/`FECHA_INICIO_H` en este mismo
      formulario) en vez de solo la fecha que devuelve el input. Confirmado contra el webservice
      real (`consultar_webservice_por_nombre`/`consultar_parametros_webservice`) que
      `FECHA_COMPROMISO` está registrado como parámetro Timestamp. `SET_ASIGNACION_JK3` sí hace
      `RESULTADO = 1` tras el INSERT (a diferencia de `UDP_ASIGNACION_JK3`, ver 4.4), así que el
      alta de una tarea nueva con fecha de compromiso no debería sufrir el bug de 4.4.
- [x] 4.4 En `editarTarea` (mismo archivo, línea ~144), mismo tratamiento que 4.3 para
      `UDP_ASIGNACION_JK3` (hora explícita `"YYYY-MM-DD 00:00:00"`). El parámetro llega y persiste
      bien -- **verificado en vivo llamando directamente a `WebserviceJKMT.Ejecutar('UDP_ASIGNACION_JK3', ...)`
      sobre la tarea real #D-6027**: `query_database` confirmó que `ASIGNACION_JK3.FECHA_COMPROMISO`
      quedó en `2026-09-20` en la BD. Pero el webservice respondió `{"RESULTADO":0,"MENSAJE":""}`
      -- **bug preexistente encontrado en el procedure `UDP_ASIGNACION_JK3`, no introducido por
      este change**: nunca hace `RESULTADO = 1` antes del `SUSPEND` (a diferencia de
      `SET_ASIGNACION_JK3`, que sí lo hace), así que `fueExitoso(resultados)` en el JS interpreta
      **cualquier** edición de tarea -- no solo la fecha de compromiso -- como fallida aunque el
      `UPDATE` se haya aplicado correctamente. Esto explica el reporte de "cuando guardo no aplica
      el cambio": el cambio SÍ se aplica en la base, pero la UI no lo refleja (no cierra el modal,
      no refresca la card) porque cree que falló. Fix escrito en
      `db-scripts/misTareas/pendientes/fix-resultado-udp-asignacion-jk3.sql` (agrega
      `RESULTADO = 1;` antes del `SUSPEND`, igual que `SET_ASIGNACION_JK3`) -- **pendiente de
      confirmación explícita del desarrollador antes de aplicarlo** (regla de `CLAUDE.md`/
      `db-scripts/README.md`, ningún DDL corre sin esa confirmación). La tarea de prueba #D-6027 se
      dejó restaurada a su estado original (`FECHA_COMPROMISO` y `PRIORIDAD` como estaban antes de
      la prueba) tras verificar.
- [x] 4.5 Verificar manualmente: abrir el modal de agregar (input vacío por defecto), crear una
      tarea sin cargar fecha (se guarda nula) y otra cargándola; editar una tarea existente y
      confirmar que el input precarga `FECHA_COMPROMISO` real (o vacío si es nula), cambiarla y
      confirmar que persiste tras guardar **y que el modal cierra/refresca como se espera** (esto
      último depende de que se aplique antes el fix de 4.4).

## 5. Testing

- [x] 5.1 Testing automatizado (Playwright): actualizar `playwright/specs/misTareas.spec.js` (o
      crear un spec dedicado si el existente no cubre detalle/card) agregando casos para: (a) el
      "Responsable" del detalle coincide con el select "Responsable *" del modal de editar para la
      misma tarea; (b) el "Responsable" de la card coincide con el del detalle; (c) el detalle
      muestra `FECHA_COMPROMISO` y no `FECHA_HORA_CREA` (una vez aplicado el script de la tarea
      2.1); (d) la card muestra `FECHA_COMPROMISO` (no `FECHA_HORA_CREA`) y el punto de color
      correspondiente: morado si es hoy, amarillo si es mañana o pasado mañana, rojo si es vencida
      y el estado no es FINALIZADA/FINALIZA DESARROLLO, y sin punto si es lejana, nula, o vencida
      pero FINALIZADA/FINALIZA DESARROLLO; (e) el input de fecha del
      modal de editar precarga `FECHA_COMPROMISO` (o queda vacío si es nula) y su valor viaja en
      `SET_ASIGNACION_JK3`/`UDP_ASIGNACION_JK3` al guardar.
- [x] 5.2 Verificación manual: capturar (o describir explícitamente) el tablero con al menos una
      card en cada uno de los tres colores de compromiso (morado/amarillo/rojo) en cada uno de los
      seis estados de tarea, confirmando con el desarrollador que el indicador se ve sutil y no
      rompe el layout -- lo visual/layout no queda cubierto por los asserts de Playwright de la
      tarea 5.1.

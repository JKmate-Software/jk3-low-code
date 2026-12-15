## 1. Base de datos (pendiente de confirmación)

- [x] 1.1 Escribir el script en `db-scripts/misTareas/pendientes/<nombre>.sql` con el
      `ALTER TABLE HORARIOS_DESARROLLADORES` que agrega `ES_EDITADO_MANUAL SMALLINT DEFAULT 0` y
      `MOTIVO_EDICION_MANUAL BLOB SUB_TYPE TEXT`, y verificar que el script quede redactado pero sin
      ejecutar.
- [x] 1.2 En el mismo script (o uno aparte en la misma carpeta `pendientes/`), redactar el
      `CREATE OR ALTER PROCEDURE EDITAR_HORARIO_MANUAL` (parámetros y contrato `RESULTADO`/
      `MENSAJE_ERROR` según design.md - Decisions), validando que `MOTIVO_EDICION_MANUAL` no venga
      vacío/nulo antes de actualizar.
- [x] 1.3 En el mismo script, redactar el `ALTER PROCEDURE GET_HORARIOS_ASIGNACION` que agrega
      `ES_EDITADO_MANUAL` y `MOTIVO_EDICION_MANUAL` al final del `RETURNS`/`SELECT`/`INTO`, sin tocar
      ninguna columna existente.
- [x] 1.4 Mostrarle el/los script(s) al desarrollador y esperar confirmación explícita antes de
      ejecutarlos; tras la confirmación (y ejecución, propia o del desarrollador), mover el archivo a
      `db-scripts/misTareas/aplicados/` con prefijo `AAAAMMDD-`.

## 2. Webservice nuevo

- [x] 2.1 Tras aplicar el script de BD, dar de alta el webservice del SP `EDITAR_HORARIO_MANUAL` con
      `crear_webservice_desde_procedure` y verificar que quede linkeado a
      `170421183-misTareas` (reflejado en `dependencias/dependencias.json` tras confirmación
      explícita, ver `skills/detectar_dependencias_faltantes.md`).

## 3. Timer de alerta de inactividad

- [x] 3.1 Declarar la constante `UMBRAL_INACTIVIDAD_TAREA_MINUTOS` en `SCRIPT` del formulario
      `170421183-misTareas` y la función que evalúa, para el desarrollador autenticado, si alguna
      tarea `EN_CURSO` (`ES_DESCANSO = 0`) supera ese umbral desde su `HORARIO_INICIO` vigente.
- [x] 3.2 En el evento `onLoad`/`FORM_SCRIPTS`, iniciar el `setInterval` que invoca esa función
      periódicamente (mismo patrón que `actualizacion-automatica-listado`) y en `onUnload` llamar
      `clearInterval`; verificar en `form.json`/`form.html` tras `compilar_y_previsualizar` que los
      eventos quedan registrados.
- [x] 3.3 Implementar el `BSConfirm` de "¿seguís trabajando en la tarea #<id>?" y, al responder "No",
      invocar la pausa (equivalente a `SET_TAREA_HORARIOS_DESA`/`SET_DESCANSO_HORARIOS_DESA` con
      `ESTADO_ASIGNACION = 'INICIADA'`) reutilizando la función ya existente que abre
      `modal-detener`/`grillaselectasig` solo cuando, tras pausar, no queda otra tarea `EN_CURSO` del
      desarrollador.
- [x] 3.4 Verificar manualmente (con captura o descripción explícita del desarrollador) los 3
      escenarios de `misTareas/alerta-inactividad-tarea-en-curso`: confirmar "Sí", confirmar "No"
      siendo la única tarea activa (aparece el selector de motivo), y confirmar "No" con otra tarea
      activa (no aparece el selector).

## 4. Edición manual de horas

- [x] 4.1 Con `crear_control`, agregar el modal de edición manual: HTML que renderiza la tarea como
      card de kanban (tamaño mayor), con 2 inputs numéricos (horas/minutos) ubicados en el lugar
      visual del bloque de tiempo total (sin tocar el bloque de "horas estimadas").
- [x] 4.2 Implementar el ícono de lápiz en hover sobre el bloque de reloj/tiempo de la card del
      tablero kanban (baja de opacidad + ícono centrado arriba), visible solo si la tarea no está
      `EN_CURSO` y tiene al menos un registro de `HORARIOS_DESARROLLADORES`; click abre el modal de
      4.1 precargado con el total actual de esa tarea.
- [x] 4.3 Agregar, con `crear_control`, un botón en el panel "Control de horarios"
      (`visorHistorial()`/`#contenedor-historial`) del detalle de la tarea -- mismo patrón que el
      botón ya existente en el panel "Descripción" --, visible solo si la tarea no está `EN_CURSO` y
      tiene al menos un registro de horario, que abre el mismo modal de 4.1 precargado con el total
      actual.
- [x] 4.4 Con `crear_evento_control`, implementar el guardado: bloquear el envío si el motivo está
      vacío (`BSNotify`); si está completo, calcular la nueva duración total (horas*60+minutos),
      ubicar el registro de `HORARIOS_DESARROLLADORES` más reciente de la tarea, recalcular su
      `HORARIO_INICIO`/`HORARIO_FIN` para que la suma total coincida con lo ingresado, y invocar el
      webservice `EDITAR_HORARIO_MANUAL` con ese `COD_HORARIOS_DESARROLLADORES` y los nuevos valores.
- [x] 4.5 Verificar manualmente que, tras guardar desde ambos disparadores, `visorHistorial()` y el
      tablero kanban se vuelven a consultar (`GET_HORARIOS_ASIGNACION`) y muestran el tiempo total
      corregido, y que los disparadores no aparecen en una tarea `EN_CURSO`.

## 5. Distinción visual en el historial

- [x] 5.1 Editar el evento ya existente `visorHistorial()` (`.js` en `eventos/`, no requiere
      `crear_evento_*` por ser código ya existente) agregando el branch de estilo para
      `ES_EDITADO_MANUAL = 1` (franja/ícono/etiqueta "Editado" + `MOTIVO_EDICION_MANUAL` visible),
      sin alterar el renderizado de cards sin edición manual.
- [x] 5.2 Tras esta tanda de cambios, correr `compilar_y_previsualizar` y verificar en frío
      (`form.json`/`form.html`) que el control/modal nuevo y el estilo de `visorHistorial()`
      compilaron según lo esperado.
- [x] 5.3 Verificación manual (captura o descripción explícita) comparando un card editado
      manualmente contra uno normal en `#contenedor-historial`.

## 6. Testing automatizado (Playwright)

- [x] 6.1 Actualizar/crear `playwright/specs/misTareas.spec.js` cubriendo: el `BSConfirm` de
      inactividad y sus 3 escenarios (Sí / No con única tarea / No con otra tarea activa), que los
      disparadores de edición manual (hover+lápiz en kanban, botón en "Control de horarios") no
      aparecen en una tarea `EN_CURSO`, el bloqueo de guardado sin motivo, y el guardado exitoso
      desde ambos disparadores reflejando el total corregido en `visorHistorial()` y en el kanban.

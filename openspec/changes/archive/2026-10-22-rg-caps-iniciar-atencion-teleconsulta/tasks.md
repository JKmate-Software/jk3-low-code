## 1. Base de datos DESARROLLO (`FUTURO64NUEVO.FDB`)

- [x] 1.1 Aplicar `db-scripts/teleconsulta/pendientes/00-turnos-columnas-atencion.sql` (agrega `CONSULTA_INICIADA SMALLINT` y `FECHA_INGRESO_SALA_CLIENTE TIMESTAMP` a `TURNOS`; respaldo en `rollback/00-turnos-columnas-atencion-rollback.sql`). Verificar con `RDB$RELATION_FIELDS` que ambas columnas existen en `TURNOS`.
- [x] 1.2 Aplicar `db-scripts/teleconsulta/pendientes/01-proc-iniciar-atencion-turno.sql` (objeto nuevo, sin rollback; requiere 1.1 en `aplicados/`). Verificar en `RDB$PROCEDURE_PARAMETERS` que `PROC_INICIAR_ATENCION_TURNO` tiene entradas `P_COD_TURNO`, `P_COD_USUARIO` y salidas `RESULTADO`, `MENSAJE_ERROR`.
- [x] 1.3 Crear el webservice `PROC_INICIAR_ATENCION_TURNO` con `crear_webservice_desde_procedure` (requiere 1.2 en `aplicados/`). Verificar con `consultar_webservice_por_nombre` y `consultar_parametros_webservice`: parámetros `P_COD_TURNO`/`P_COD_USUARIO`.
- [x] 1.4 Confirmar con `consultar_webservice_por_nombre` que el webservice `PROC_VALIDA_FIN_CONSULTA` existe en DESARROLLO.

## 2. Turnos (`JK3-ADA/Forms/1000010140-turnos`)

- [x] 2.1 Leer `AGENTS.md` del formulario. Agregar al `TEXTO` del HTMLBOX `CONTROL_FORM_11208742` (id 11208742) la leyenda `div_referencias_caps` (oculta por defecto) con "Sin llegada" (blanco), "En espera" (`#F7B92F`; originalmente `#f5f5dc`, cambiado a pedido del desarrollador el 2026-10-21), "Siendo atendido" (`lime`), "Finalizado" (`#1f801c`), con `modificar_control` reescribiendo el `TEXTO` completo a partir del valor actual de `form.json`. Verificar tras compilar (4.1) que `div_referencias_1` y `div_referencias_2` siguen intactos.
- [x] 2.2 En `eventos/1000010140-FORM_ONLOAD.js`, con `existePrecompilador("PRJ_CAPS")` mostrar `#div_referencias_caps` en lugar de `#div_referencias_1`/`#div_referencias_2`. Escribir el archivo completo y releerlo en frío contra el original.
- [x] 2.3 En `eventos/1000010140-FORM_SCRIPTS.js`, `procesarYllenarGrillaTurnos()`: con `PRJ_CAPS`, `MOTIVO` = `datos.SERVICIO` antes de calcular `motivoEscapado`/`motivoSinHtml` (spec `turnos/motivo-consulta-prestaciones`). Verificar releyendo la función que el enlace a Teleconsulta usa el mismo valor.
- [x] 2.4 En `FORM_SCRIPTS.js`, rama `PRJ_CAPS` en `pintargrilla()` con la prioridad Finalizado → Siendo atendido → En espera → Sin llegada, usando `FuncionesGrillas.pintarFila`, y `validarAsistencia()` sin gris para `PRJ_CAPS` (spec `turnos/estado-atencion-turnos`). Verificar releyendo que las ramas AMSA, Arévalo y general no cambiaron.
- [x] 2.5 En `FORM_SCRIPTS.js`, extraer el flujo AMSA de `PROC_VALIDA_FIN_CONSULTA` + `setFinalizarConsulta` a `validarConsultaPendiente(continuar)` y usarlo en `linkIrAVista()` para AMSA y para `PRJ_CAPS`; con `PRJ_CAPS` no llamar a `WS_PROC_MARCAR_ATENCION_MEDICO`. Verificar releyendo que la rama general sigue llamándolo y que AMSA conserva su comportamiento.
- [x] 2.6 Linkear `PROC_VALIDA_FIN_CONSULTA` al formulario 1000010140 con `linkear_webservice_formulario` y verificar que aparece en `dependencias/dependencias.json`.

## 3. Teleconsulta (`JK3-ADA/Forms/1000010148-teleconsulta`)

- [x] 3.1 Leer `AGENTS.md` del formulario. Agregar al `TEXTO` del HTMLBOX `CONTROL_FORM_10001101` (id 10001101) el botón `<button type="button" class="btn btn-primary-icon mr-2 botonera" id="btneraIniciarAtencion" style="display:none" onclick="iniciarAtencionCaps()">` (ícono `fa-user-doctor`, texto "Iniciar<br/>Atención") como primer botón de la primera fila, con `modificar_control` reescribiendo el `TEXTO` completo a partir de `form.json`. Verificar tras compilar (4.1) que los demás botones (`btneraVerRecetario` … `btneraVerLicenciaMedica`) y los modales siguen presentes.
- [x] 3.2 En `eventos/1000010148-FORM_SCRIPTS.js`, agregar `iniciarAtencionCaps()` (llama `PROC_INICIAR_ATENCION_TURNO` con `P_COD_TURNO: _cod_turno`, `P_COD_USUARIO: _cod_usuario`; `BSAlert` con `MENSAJE_ERROR` si `RESULTADO = 0`; si OK, `_atencionAbiertaCaps = true` y botón deshabilitado con texto "Atención iniciada"). Requiere 1.3 y 3.7. Verificar releyendo que no se usa `fetch`/`$.ajax`.
- [x] 3.3 En `FORM_SCRIPTS.js`, `guardarConsultaMed()`: con `PRJ_CAPS` y turno, tras un guardado exitoso (`setInsConsultaMedica`/`setActConsultaMedica`) llamar a `PROC_INICIAR_ATENCION_TURNO` y poner `_atencionAbiertaCaps = true` (design D2). Verificar releyendo que el flujo de `botonFinalizar` no cambió de orden.
- [x] 3.4 En `FORM_SCRIPTS.js`, `finalizarConsulta()`: quitar la rama especial de `PRJ_CAPS` para que use `BSConfirm` + `botonFinalizar = 1` + `guardarConsultaMed()` como los demás; tras `setFinalizarConsulta` exitoso, `_atencionAbiertaCaps = false`. Comentar el código reemplazado con fecha y change (no borrarlo). Verificar releyendo.
- [x] 3.5 En `FORM_SCRIPTS.js`, handler `$(window).on('beforeunload', ...)` y `mousedown` delegado sobre `.botonera`, `#btnFinalizarconsultaMed` y `#btnVolverConsultaOrigen` que pone `_navegacionInternaCaps = true` (design D7), ambos solo con `PRJ_CAPS`. En `volverpaganterior()`, con `_atencionAbiertaCaps` y `_cod_consulta` grabada, `SWConfirm` "¿Terminó de atender al paciente?" → `setFinalizarConsulta` si confirma. Verificar releyendo.
- [x] 3.6 En `eventos/1000010148-FORM_ONLOAD.js`, mostrar `#btneraIniciarAtencion` solo con `existePrecompilador("PRJ_CAPS")` y `_cod_turno` con valor. Escribir el archivo completo y releerlo en frío contra el original.
- [x] 3.7 Linkear `PROC_VALIDA_FIN_CONSULTA` y `PROC_INICIAR_ATENCION_TURNO` (requiere 1.3) al formulario 1000010148 con `linkear_webservice_formulario` y verificar que ambos aparecen en `dependencias/dependencias.json`.

## 4. Compilación y verificación estructural

- [x] 4.1 `compilar_y_previsualizar` de 1000010140 y de 1000010148, esperar `exitoso: true`, y con lectura fresca buscar en `form.html` `div_referencias_caps` (turnos) y `btneraIniciarAtencion` (teleconsulta); confirmar que siguen `div_referencias_1`, `div_referencias_2`, `btneraVerRecetario` y `btnsolicitudExamen`.

## 5. Publicación a CAPS

- [x] 5.1 (Desarrollador) Publicar a CAPS, por el circuito habitual, los formularios 1000010140 y 1000010148, el SP `PROC_INICIAR_ATENCION_TURNO` y el webservice `PROC_INICIAR_ATENCION_TURNO` (y `PROC_VALIDA_FIN_CONSULTA` si aún no está). Las columnas de `TURNOS` ya existen en CAPS. Verificar con `firebird-testing-caps`: `describe-procedure PROC_INICIAR_ATENCION_TURNO` y un `SELECT` en `METODOS_WEBSERVICES` con ambos webservices.

## 6. Testing

- [x] 6.1 Testing automatizado (Playwright): `teleconsulta` y `turnos` ya están en `playwright/formularios.json`; el smoke genérico los cubre (`npm test -- -g "teleconsulta"` y `npm test -- -g "turnos"`). No hace falta spec nuevo. En DESARROLLO es solo smoke: la grilla de Turnos no carga datos porque `PROC_GET_TURN_PROF_FEC_OCU` no existe en esa base.
- [x] 6.2 Testing con Claude in Chrome contra la instancia de testing de CAPS (requiere 5.1), con turnos reales: (a) abrir la HC de un turno de hoy en espera no cambia `FECHA_HORA_ASISTIO` (consulta con `firebird-testing-caps`); (b) "Iniciar atención" sobre un turno sin llegada carga `ASISTIO`, `FECHA_ATENDIO`, `FECHA_HORA_ASISTIO`, `CONSULTA_INICIADA`; (c) guardar sin iniciar deja el mismo estado; (d) Finalizar graba `FECHA_FINALIZAR_ORIENTACION`; (e) cada botón de la botonera navega sin aviso del navegador; (f) volver a Turnos con consulta abierta pregunta y finaliza; (g) abrir otro paciente con consulta abierta pregunta (`PROC_VALIDA_FIN_CONSULTA`); (h) "Motivos de la Consulta" muestra las prestaciones.
- [x] 6.3 Verificación manual (con captura del desarrollador): colores de la grilla de Turnos para los cuatro estados coinciden con la leyenda CAPS; el aviso del navegador aparece al cerrar la pestaña con atención abierta; en un cliente sin `PRJ_CAPS` (DESARROLLO) Turnos y Teleconsulta se ven y se comportan como antes.

## 7. Correcciones de la prueba en CAPS (2026-10-20)

- [x] 7.1 En `eventos/1000010140-FORM_ONLOAD.js`, poner la fecha de hoy y la leyenda al principio (antes de `ocultarColumnasPRJ()`); con `PRJ_CAPS`, no pedir la grilla desde el `onLoad` (design D8). Escribir el archivo completo y releerlo en frío.
- [x] 7.2 En `eventos/1000010140-FORM_SCRIPTS.js`, con `PRJ_CAPS`, cargar la grilla cuando se resuelve `cod_proveedor` en los dos caminos de sesión (`CodMedicoSeleccionado` y `user.COD_MEDICO`). Verificar releyendo que la rama de otros clientes no cambió.
- [x] 7.3 En `FORM_SCRIPTS.js` de Turnos, pintado CAPS con `css` de fondo y color de texto sobre cada fila, y repintado en `draw.dt` de `GRILLA_TURNOS` (design D5). Verificar releyendo que AMSA, Arévalo y la rama general no cambiaron.
- [x] 7.4 En `FORM_SCRIPTS.js` de Turnos, `validarConsultaPendiente` recibe la fecha del turno desde la rama `PRJ_CAPS` de `linkIrAVista()` (design D7). Verificar releyendo que AMSA sigue usando `#txtfecha`.
- [x] 7.5 En `eventos/1000010148-FORM_SCRIPTS.js`, con `PRJ_CAPS`, precargar `txtMotivo` con `_motivo` y conservarlo en `getConsultaMedica()` si la consulta grabada no trae `MOTIVO` (design D9, spec `turnos/motivo-consulta-prestaciones`). Verificar releyendo.
- [x] 7.6 `compilar_y_previsualizar` de 1000010140 y 1000010148, esperar `exitoso: true` y releer en frío `form.html` y los eventos tocados.
- [x] 7.8 En `eventos/1000010148-FORM_SCRIPTS.js`, `guardarConsultaMed()`: con `PRJ_CAPS` y `botonFinalizar == 1`, tras `setInsConsultaMedica` exitoso llamar a `setFinalizarConsulta` y volver a `/abm/turnos` (design D10). Verificar releyendo que el resto de los clientes no cambió; compilar 1000010148 y releer en frío.
- [x] 7.7 (Desarrollador) Volver a publicar en CAPS y repetir la prueba de Sebastián: Turnos abre con fecha, leyenda y turnos de hoy sin tocar "Cargar"; abrir un paciente no da error; "Iniciar atención" y al volver el turno está en verde lima; "Motivo de la consulta" de Teleconsulta muestra las prestaciones. Se marca con la descripción del desarrollador.

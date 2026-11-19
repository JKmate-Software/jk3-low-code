## Context

Ver `proposal.md` (Why) y el relevamiento en
`docs/explorations/caps-teleconsulta-turnos-atendido-validacion.md`. Restricciones que condicionan el
diseño:

- Todo se desarrolla en DESARROLLO (formularios vía `jk3-DESARROLLO`, objetos de BD en
  `FUTURO64NUEVO.FDB`) y llega a CAPS (`firebird-testing-caps`, `PUBLICACION3.FDB`) por publicación.
- Varios SP del módulo médico (`PROC_GET_TURN_PROF_FEC_OCU`, `PROC_MARCAR_ATENCION_MEDICO`,
  `PROC_ACTUALIZAR_CONSULTAS_MED`) **no existen en DESARROLLO**: el flujo completo solo puede probarse
  en CAPS. `TURNOS.CONSULTA_INICIADA` y `TURNOS.FECHA_INGRESO_SALA_CLIENTE` existen en CAPS pero no en
  DESARROLLO: se agregan para alinear la tabla. `PROC_VALIDA_FIN_CONSULTA` sí existe en DESARROLLO
  (SP y webservice 112081159), pero su webservice no está en la base de CAPS.
- `TURNOS.FECHA_HORA_ASISTIO` ("atendido por el médico") hoy lo graban tres caminos: abrir la HC
  (`PROC_MARCAR_ATENCION_MEDICO`), el primer guardado (`PROC_INS_CONSULTAS_MEDICAS`, con
  `FECHA_CONSULTA` sin hora) y las actualizaciones (`PROC_ACTUALIZAR_CONSULTAS_MED`). Son SP
  compartidos con otros clientes.
- `TURNOS.CONSULTA_INICIADA` (SMALLINT) existe, está vacía en el 100% de los turnos y ningún SP o
  trigger la usa.
- Precompiladores activos en CAPS: `PRJ_CAPS`, `PRJ_PARAGUAY` (no `PRJ_AMSA`): Turnos pinta con la rama
  general de `pintargrilla()` y muestra la leyenda de AMSA (`div_referencias_1`).
- La botonera de Teleconsulta y la leyenda de Turnos son HTML dentro de HTMLBOX (`COD_TIPO_CONTROL`
  29): `CONTROL_FORM_10001101` y `CONTROL_FORM_11208742`.

## Goals / Non-Goals

**Goals:**
- Que "atendido" lo dispare una acción explícita del médico (botón o guardado), nunca abrir la HC.
- No modificar objetos de BD existentes (salvo agregar a `TURNOS` dos columnas nulas que ya existen
  en CAPS) ni el comportamiento de otros clientes.

**Non-Goals:**
- Bloquear el cambio de pestaña o el cierre del navegador (no es posible; solo el aviso genérico).
- Precisión de hora en `FECHA_HORA_ASISTIO` cuando el primer guardado la pisa con fecha sin hora
  (comportamiento actual de `PROC_INS_CONSULTAS_MEDICAS`, ver Riesgos).
- Corregir el bug de `PROC_MARCAR_ATENCION_MEDICO` (`COD_PROFESIONAL = 1` fijo): con `PRJ_CAPS` deja de
  llamarse.
- El webservice `llamarTurnoPaciente`, inexistente en la base de CAPS.

## Decisions

### D1. SP nuevo `PROC_INICIAR_ATENCION_TURNO` en vez de ajustar los existentes
Público, con contrato `RESULTADO`/`MENSAJE_ERROR` (`firebird-conventions`), parámetros
`P_COD_TURNO`, `P_COD_USUARIO`. Idempotente: marca la llegada solo si falta (sin pisar
`FECHA_ATENDIO`/`COD_USUARIO_ASISTIO`), `FECHA_HORA_ASISTIO = COALESCE(FECHA_HORA_ASISTIO,
CURRENT_TIMESTAMP)`, `CONSULTA_INICIADA = 1`. Rechaza turnos inexistentes o anulados.
- *Alternativa descartada:* modificar `PROC_MARCAR_ATENCION_MEDICO` y `PROC_INS_CONSULTAS_MEDICAS`.
  Son compartidos, requerirían rollback y análisis de impacto, y el desarrollador eligió no tocarlos.
- Nombre de 27 caracteres (límite 31). No lleva prefijo `PROC_INS_`/`PROC_GET_` porque es una acción de
  estado; sigue el estilo de `PROC_MARCAR_ATENCION_MEDICO`.

### D2. "Guardar sin iniciar" se resuelve en el JS, después del guardado
Con `PRJ_CAPS`, tras un `setInsConsultaMedica`/`setActConsultaMedica` exitoso,
`guardarConsultaMed()` llama a `PROC_INICIAR_ATENCION_TURNO`. Se llama **después** (no antes) porque
`PROC_INS_CONSULTAS_MEDICAS` pisa `FECHA_HORA_ASISTIO` igual; así el SP nuevo solo completa la llegada y
`CONSULTA_INICIADA`, y el resultado es el mismo que si se hubiera iniciado.
- *Alternativa descartada:* que `PROC_INS_CONSULTAS_MEDICAS` marque la llegada (SP compartido, D1).

### D3. Objetos de BD en DESARROLLO
Decisión del desarrollador: JS y procedures se desarrollan en DESARROLLO.
- Script `00`: agrega `CONSULTA_INICIADA SMALLINT` y `FECHA_INGRESO_SALA_CLIENTE TIMESTAMP` a `TURNOS`
  (`EXECUTE BLOCK` idempotente; en CAPS ya existen). Respaldo en `rollback/`.
- Script `01`: crea `PROC_INICIAR_ATENCION_TURNO` (D1).
- El webservice `PROC_INICIAR_ATENCION_TURNO` se crea con `crear_webservice_desde_procedure` y se
  linkea a Teleconsulta; `PROC_VALIDA_FIN_CONSULTA` (ya existente) se linkea a ambos formularios. Los
  dos quedan en `dependencias.json`.
- SP, webservices y formularios llegan a CAPS por el circuito habitual de publicación.
- *Alternativa descartada:* crear el SP y el webservice a mano en la base de CAPS: quedarían fuera del
  catálogo de DESARROLLO y una publicación futura no los conocería.

### D4. Botón y leyenda como HTML dentro de los HTMLBOX existentes
El botón `btneraIniciarAtencion` se agrega al `TEXTO` de `CONTROL_FORM_10001101` (primer botón de la
primera fila de la botonera), con `style="display:none"`; `FORM_ONLOAD` lo muestra con
`existePrecompilador("PRJ_CAPS")` y turno. La leyenda `div_referencias_caps` se agrega al `TEXTO` de
`CONTROL_FORM_11208742`, oculta por defecto. Ambos con `modificar_control` reescribiendo el `TEXTO`
completo (se parte del valor actual de `form.json` y se verifica en frío que no se perdió nada).
- *Alternativa descartada:* `crear_control` BUTTON aparte: quedaría fuera de la botonera visual.

### D5. Colores por estado en `pintargrilla()` con rama `PRJ_CAPS`
Se agrega una rama `existePrecompilador("PRJ_CAPS")` antes de la rama general, con la prioridad
Finalizado → Siendo atendido → En espera → Sin llegada (spec `turnos/estado-atencion-turnos`), y
`validarAsistencia()` no aplica el gris para CAPS. Todos los campos ya vienen de
`PROC_GET_TURN_PROF_FEC_OCU` (`FINALIZADO`, `FECHA_HORA_ASISTIO`, `ASISTIO`).
- Ajuste tras la prueba en CAPS: `FuncionesGrillas.pintarFila()` ignora el color de texto, así que la
  rama CAPS aplica `css({"background-color", "color"})` directamente sobre cada fila, y la grilla se
  repinta en su evento `draw.dt` (ordenar, paginar o el refresco automático no borran el color).
- *Trade-off con BD-01* (lógica en la BD): el estado se decide en JS, igual que hoy para todos los
  clientes; moverlo al SP implicaría modificar `PROC_GET_TURN_PROF_FEC_OCU` (compartido).

### D6. Motivo = `SERVICIO` en el JS
En `procesarYllenarGrillaTurnos()`, con `PRJ_CAPS`, `MOTIVO` se toma de `datos.SERVICIO` antes de
escapar y armar el enlace, de modo que el `motivo` de la URL también lleve las prestaciones. La columna
"Servicio" (`CONTROL_GRID_1000192_14`) sigue oculta.

### D7. Salida con atención abierta
- Teleconsulta mantiene `_atencionAbiertaCaps` (true tras iniciar o guardar, false tras finalizar).
  Un handler `beforeunload` (registrado con jQuery `$(window).on('beforeunload', ...)`) devuelve el
  aviso solo si `_atencionAbiertaCaps` y no `_navegacionInternaCaps`.
- `_navegacionInternaCaps` se pone en true con un handler delegado `mousedown` sobre `.botonera`,
  `#btnFinalizarconsultaMed` y el botón de volver, que corre antes de que la navegación por
  `location.href` dispare `beforeunload`.
- Al volver a Turnos (`volverpaganterior()`) con consulta grabada sin finalizar, `SWConfirm`
  "¿Terminó de atender al paciente?" → `setFinalizarConsulta` si confirma.
- En Turnos, `linkIrAVista()` con `PRJ_CAPS` reutiliza el flujo AMSA de `PROC_VALIDA_FIN_CONSULTA`,
  extraído a `validarConsultaPendiente(continuar, continuarSiCancela, fecha)`. CAPS pasa la fecha del
  turno elegido; AMSA no la pasa y sigue usando `#txtfecha`.

### D8. Carga inicial de Turnos
- El `onLoad` pone la fecha de hoy y la leyenda antes que `ocultarColumnasPRJ()` y el resto, para que
  un error del DataTable todavía no inicializado no las deje sin cargar. El reordenamiento aplica a
  todos los clientes sin cambiarles el resultado.
- Con `PRJ_CAPS`, la grilla se pide cuando la sesión devuelve `cod_proveedor` (por
  `CodMedicoSeleccionado` o por `user.COD_MEDICO`), no desde el `onLoad`. Evita la carrera, previa al
  change, que dejaba la grilla vacía hasta tocar "Cargar".

### D10. Finalizar una consulta nueva
`finalizarConsulta()` pone `botonFinalizar = 1` y llama a `guardarConsultaMed()`. La actualización
(`actualizarConsultaMed`) ya finaliza con esa marca, pero la inserción (`setInsConsultaMedica`) la
ignoraba: la consulta quedaba grabada y abierta (prueba en CAPS, turno 452994 / consulta 7939). Con
`PRJ_CAPS`, tras una inserción exitosa con `botonFinalizar == 1` se llama a `setFinalizarConsulta` y se
vuelve a `/abm/turnos`, marcando la navegación como interna para que no salte el aviso del navegador.
- Alcance solo CAPS (decisión del desarrollador): en los demás clientes que no son AMSA el bug sigue
  igual que antes del change.

### D9. Motivo en Teleconsulta
Con `PRJ_CAPS`, `txtMotivo` se carga con `_motivo` (parámetro `motivo` de la URL, que trae las
prestaciones desde Turnos). En `getConsultaMedica()`, el `MOTIVO` de la consulta grabada solo lo pisa
si no viene vacío.

## Risks / Trade-offs

- [`PROC_INS_CONSULTAS_MEDICAS` pisa `FECHA_HORA_ASISTIO` con fecha sin hora en el primer guardado] →
  Se acepta (comportamiento actual); `CONSULTA_INICIADA` y el color no dependen de la hora.
- [Iniciar sin guardar no crea consulta: `PROC_VALIDA_FIN_CONSULTA` (INNER JOIN a `CONSULTAS_MEDICAS`)
  no lo detecta como pendiente] → El turno queda verde lima; la pregunta al salir solo aplica cuando
  hay consulta grabada. Documentado en la spec.
- [`beforeunload` puede dispararse en una navegación interna no contemplada] → Verificación con Claude
  in Chrome de cada botón de la botonera; si aparece uno, se agrega al selector del `mousedown`.
- [Reescribir el `TEXTO` completo de un HTMLBOX grande puede perder contenido] → Partir del `TEXTO`
  de `form.json`, diff en frío tras compilar.
- [`ALTER TABLE TURNOS` en DESARROLLO] → Solo agrega columnas nulas. Verificado (2026-10-20) que
  ningún SP, trigger ni vista hace `INSERT INTO TURNOS VALUES/SELECT` sin lista de columnas ni
  `SELECT * FROM TURNOS`.
- [La prueba funcional solo es posible en CAPS] → En DESARROLLO faltan los SP del módulo médico; ahí
  solo smoke. La prueba funcional (task 6.2) se hace en CAPS tras publicar.
- [Error intermitente al abrir un paciente desde Turnos (prueba en CAPS, 2026-10-20)] → No se
  reprodujo con la consola abierta. La causa probable es la validación con `#txtfecha` vacío o el
  profesional sin resolver; D7 (fecha del turno) y D8 lo previenen, y se valida en la task 7.7.

## Migration Plan

1. Scripts `00` y `01` en DESARROLLO (tras la confirmación de `jkmate-apply`).
2. Webservice `PROC_INICIAR_ATENCION_TURNO` con `crear_webservice_desde_procedure` y links a los
   formularios.
3. Cambios de formulario en DESARROLLO y compilación.
4. Publicación a CAPS por el circuito habitual y prueba en CAPS.
5. Rollback: revertir los eventos (`COD_MODIFICACION` anterior en `PROCESOS_SISTEMAS_EVENTOS`) y el
   `TEXTO` de los HTMLBOX; eliminar el webservice `PROC_INICIAR_ATENCION_TURNO`;
   `DROP PROCEDURE PROC_INICIAR_ATENCION_TURNO`; y luego
   `rollback/00-turnos-columnas-atencion-rollback.sql`.

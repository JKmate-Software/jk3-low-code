**Tarea JKmate:** #6397 -- CAPS - Botón "Iniciar atención" en Teleconsulta, cierre de consulta y colores de estado en Turnos

## Why

En CAPS, abrir la historia clínica de un paciente desde Turnos lo marca como atendido aunque el médico
solo lo esté mirando, lo que falsea cobros y estadísticas. Además la consulta nunca se cierra
(Finalizar solo guarda con `PRJ_CAPS`), la leyenda de colores de Turnos es la de AMSA y no coincide
con lo que se pinta, y la columna "Motivos de la Consulta" muestra notas de recepción en vez de las
prestaciones visadas. Necesidad confirmada con el cliente vía Sebastián
(`docs/explorations/caps-teleconsulta-turnos-atendido-validacion.md`).

## What Changes

Todo condicionado a `existePrecompilador("PRJ_CAPS")`; sin `PRJ_CAPS` el comportamiento no cambia.

- Teleconsulta: botón **"Iniciar atención"** en la botonera (junto a "Receta Médica", "Adjuntar
  Documento", "Solicitud de Examen"). Marca la llegada del paciente si recepción no la marcó y lo deja
  como atendido.
- Teleconsulta: guardar la consulta sin haber iniciado deja el turno igual que si se hubiera iniciado.
- Teleconsulta: **Finalizar** cierra la consulta (como en el resto de los clientes, con confirmación).
- Teleconsulta: con una atención iniciada sin finalizar, al cerrar o recargar la pestaña se muestra el
  aviso del navegador, y al volver a Turnos se pregunta si terminó de atender.
- Turnos: abrir la historia clínica **deja de marcar** al paciente como atendido.
- Turnos: al abrir otro paciente con una consulta sin finalizar, se pregunta si terminó de atenderla
  (mismo flujo que AMSA).
- Turnos: colores por estado (blanco sin llegada, naranja `#F7B92F` en espera, verde lima siendo atendido, verde
  oscuro finalizado) y una leyenda propia que coincide.
- Turnos: "Motivos de la Consulta" muestra las prestaciones del turno (detalle de la visación), y ese
  texto es el que se pasa a Teleconsulta.
- Correcciones de la prueba en CAPS (2026-10-20):
  - Teleconsulta: el campo "Motivo de la consulta" muestra las prestaciones del turno.
  - Turnos: al abrir, la fecha de hoy y la leyenda se cargan siempre, y la grilla se pide cuando se
    conoce el profesional (ya no hace falta tocar "Cargar").
  - Turnos: los colores se mantienen después de ordenar, paginar o del refresco automático, y el texto
    pasa a blanco sobre verde oscuro.
  - Turnos: la consulta pendiente se valida con la fecha del turno elegido, no con el campo de fecha.
- Base DESARROLLO: columnas `CONSULTA_INICIADA` y `FECHA_INGRESO_SALA_CLIENTE` en `TURNOS` (ya
  existen en CAPS), SP nuevo `PROC_INICIAR_ATENCION_TURNO` y su webservice. Llegan a CAPS por
  publicación, junto con `PROC_VALIDA_FIN_CONSULTA`.

## Capabilities

### New Capabilities
- `teleconsulta/inicio-atencion-paciente`: botón "Iniciar atención" y equivalencia con guardar sin
  iniciar.
- `teleconsulta/cierre-consulta-y-salida`: Finalizar que cierra la consulta y avisos al salir con una
  atención abierta.
- `turnos/estado-atencion-turnos`: abrir la HC no marca atendido, pregunta por consulta pendiente al
  abrir otro paciente, colores por estado y leyenda.
- `turnos/motivo-consulta-prestaciones`: motivo de consulta = prestaciones del turno.

### Modified Capabilities
_Ninguna (no hay specs previas de estos formularios)._

## Impact

- **Formularios afectados:**
  - `JK3-ADA/Forms/1000010148-teleconsulta/`: HTMLBOX `CONTROL_FORM_10001101` (botonera),
    `eventos/1000010148-FORM_SCRIPTS.js` (`finalizarConsulta`, `guardarConsultaMed`, funciones
    nuevas), `eventos/1000010148-FORM_ONLOAD.js`.
  - `JK3-ADA/Forms/1000010140-turnos/`: HTMLBOX `CONTROL_FORM_11208742` (leyenda),
    `eventos/1000010140-FORM_SCRIPTS.js` (`linkIrAVista`, `pintargrilla`, `validarAsistencia`,
    `procesarYllenarGrillaTurnos`), `eventos/1000010140-FORM_ONLOAD.js`.
- **Tools MCP:** `modificar_control` (TEXTO de los dos HTMLBOX), Edit sobre los `.js` de eventos
  existentes, `crear_webservice_desde_procedure` (`PROC_INICIAR_ATENCION_TURNO`),
  `linkear_webservice_formulario`, `compilar_y_previsualizar`.
- **Base de datos (DESARROLLO, `FUTURO64NUEVO.FDB`; llega a CAPS por publicación):**
  - Modificado: tabla `TURNOS`, se agregan `CONSULTA_INICIADA SMALLINT` y
    `FECHA_INGRESO_SALA_CLIENTE TIMESTAMP` (ya existen en CAPS)
    (`db-scripts/teleconsulta/pendientes/00-turnos-columnas-atencion.sql`, respaldo en `rollback/`).
    Riesgo bajo: solo columnas nulas; ningún SP, trigger ni vista hace `INSERT` sin lista de columnas
    ni `SELECT *` sobre `TURNOS`. `JKMT_DONDE_SE_USA` no aplica (cubre procedures/webservices, no
    tablas).
  - Nuevo: `PROC_INICIAR_ATENCION_TURNO` (`db-scripts/teleconsulta/pendientes/01-proc-iniciar-atencion-turno.sql`).
  - Nuevo: webservice `PROC_INICIAR_ATENCION_TURNO`, vía `crear_webservice_desde_procedure`.
  - Webservice `PROC_VALIDA_FIN_CONSULTA`: ya existe en DESARROLLO; llega a CAPS por publicación.
- **Dependencias:** `PROC_VALIDA_FIN_CONSULTA` se declara en `dependencias.json` de ambos
  formularios; `PROC_INICIAR_ATENCION_TURNO`, en el de Teleconsulta.
- **Sin cambios** para AMSA, Odontos, Arévalo, Santa Rosa ni Paviotti.

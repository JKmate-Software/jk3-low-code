**Tarea JKmate:** #7020 -- Alerta de inactividad, edicion manual de horas y trazabilidad en control de horarios (misTareas)

## Why

En `abm/misTareas`, una tarea en curso que queda iniciada sin pausar (olvido al cortar la jornada, o
un fin de semana de por medio) sigue sumando horas sin ningún tope -- caso real observado: la tarea
#D-6252 acumuló 287:27:36 por este motivo. Hoy no hay forma de corregir esas horas ni de detectar a
tiempo que una tarea quedó corriendo de más.

## What Changes

- Un timer dispara un `BSConfirm` cuando una tarea `EN_CURSO` (no `ES_DESCANSO`) supera un umbral de
  tiempo sin pausarse, preguntando si se sigue trabajando en ella.
  - Responder "Sí" cierra la alerta sin cambios; la tarea sigue corriendo.
  - Responder "No" pausa la tarea (`ESTADO_ASIGNACION = 'INICIADA'`), reutilizando el mismo flujo de
    `modal-detener`/`grillaselectasig` que ya exige motivo de pausa/descanso cuando el desarrollador
    queda sin ninguna otra tarea activa (capability existente
    `misTareas/forzar-descanso-al-finalizar-unica-tarea`) -- el selector solo aparece si, tras
    pausar, no queda otra tarea en curso.
- Nueva acción para editar manualmente el **tiempo total acumulado** de una tarea (no un registro
  puntual), exigiendo un motivo/justificación obligatorio antes de confirmar. Dos disparadores abren
  el mismo modal:
  - Hover sobre el bloque de reloj/tiempo de la card en el tablero kanban (baja la opacidad del
    contenido y aparece un ícono de lápiz centrado arriba); click abre el modal.
  - Botón en el panel "Control de horarios" del detalle de la tarea, equivalente al botón de edición
    ya existente en el panel "Descripción".
  - Ambos disparadores solo están disponibles para tareas que **no** están `EN_CURSO`.
  - El modal renderiza la tarea como card (estilo kanban, más grande) con 2 inputs numéricos (horas y
    minutos) ubicados donde se muestra el tiempo total en la card real (no toca "horas estimadas"),
    precargados con el total actual.
  - Al guardar, el ajuste se aplica sobre el registro de `HORARIOS_DESARROLLADORES` **más reciente**
    de esa tarea, recalculando su `HORARIO_INICIO`/`HORARIO_FIN` para que la nueva suma total
    coincida con el valor ingresado.
- El panel "Control de horarios" (`visorHistorial()`/`#contenedor-historial`) distingue visualmente
  los registros editados manualmente de los generados por inicio/pausa automáticos (estilo/ícono/
  etiqueta "Editado" + motivo visible).

## Capabilities

### New Capabilities
- `misTareas/alerta-inactividad-tarea-en-curso`: timer + `BSConfirm` de "¿seguís trabajando?" sobre
  una tarea en curso que supera el umbral sin pausarse, y la pausa condicional resultante (con o sin
  selector de motivo de descanso según si queda otra tarea activa).
- `misTareas/edicion-manual-horas-tarea`: dos disparadores de UI (hover+lápiz en kanban, botón en panel
  "Control de horarios") que abren un modal con formato de card para editar el tiempo total
  acumulado de una tarea no `EN_CURSO` (ajustando el registro más reciente), con motivo obligatorio.

### Modified Capabilities
- `misTareas/visor-historial-horarios-card`: agrega un requirement de distinción visual (borde/
  ícono/etiqueta) para los registros marcados como editados manualmente, mostrando también el motivo
  de la edición.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/170421183-misTareas/eventos/` --
  - evento de formulario (`onLoad`/`FORM_SCRIPTS`): registrar el timer de inactividad y su
    `clearInterval` en `onUnload` (mismo patrón que `actualizacion-automatica-listado`).
  - reuso de `modal-detener`/`grillaselectasig` (sin tocar su lógica interna, solo un nuevo disparador
    además del drag-and-drop).
  - nuevo control/modal para editar horas manualmente, con su evento de guardado.
  - `visorHistorial()` (`#contenedor-historial`): nuevo branch de estilo para registros editados.
- **Tools MCP**: `crear_control`/`crear_evento_control`/`crear_evento_formulario` para el modal de
  edición manual y el timer; `crear_webservice_desde_procedure` para linkear el SP nuevo;
  `modificar_control`/edición directa de `visorHistorial()` (evento ya existente) para el estilo de
  registros editados; `compilar_y_previsualizar` al final de la tanda.
- **Cambios de BD** (requieren script en `db-scripts/`, ver tasks.md):
  - `ALTER TABLE HORARIOS_DESARROLLADORES` agregando `ES_EDITADO_MANUAL SMALLINT` y
    `MOTIVO_EDICION_MANUAL BLOB SUB_TYPE TEXT`.
  - SP nuevo para la edición manual (naming y contrato a definir en design.md).
  - `ALTER PROCEDURE GET_HORARIOS_ASIGNACION` agregando `ES_EDITADO_MANUAL`/`MOTIVO_EDICION_MANUAL`
    al `RETURNS` -- **riesgo BAJO** (agrega columnas de salida, no quita/renombra/cambia tipos).
    Consumidores detectados vía `JKMT_DONDE_SE_USA('GET_HORARIOS_ASIGNACION', NULL, NULL, NULL)`:
    `abm/control_horarios_desarrolladores` (riesgo BAJO), `abm/misTareas` (riesgo BAJO, es el propio
    formulario de este change), `abm/panel_desarrolladores` (riesgo BAJO).
- **Dependencias nuevas**: el webservice del SP de edición manual debe declararse en
  `dependencias/dependencias.json` de `170421183-misTareas` tras confirmación explícita.

**Tarea JKmate:** #6047 -- Mis Manuales: habilitar apertura de ayuda asistida desde "Abrir"

## Why

El formulario "Mis Manuales" (`1125813953-misManuales`) fue rediseñado visualmente (change
`2026-09-17-fl-mis-manuales-rediseno-visual`) dejando a propósito el texto de acción
"Abrir"/"Repasar" de cada ayuda como puramente visual, sin ninguna acción real. Es el primer
botón fijo de una serie que se va a ir habilitando: hoy el usuario ve sus manuales pendientes
pero no puede efectivamente abrir ninguno desde ahí, tiene que ir a buscar la ayuda asistida por
otro camino.

## What Changes

- Al hacer click en el texto de acción "Abrir" (ayuda pendiente) o "Repasar" (ayuda completada)
  de una fila de ayuda, se dispara la ejecución de la ayuda asistida real correspondiente a esa
  ayuda (`COD_AYUDA_ASISTIDA_JK3`) -- la misma experiencia que ya tiene el usuario cuando corre
  una ayuda asistida desde el formulario/proceso original.
- El resto de la fila de ayuda (fuera del texto de acción), los filtros visuales, el marcado
  manual de progreso y la tarjeta "Seguí por acá" siguen sin ninguna acción real -- quedan fuera
  de alcance de este change.
- Se documenta (en `design.md`) el mecanismo de la plataforma para ejecutar una ayuda asistida a
  partir de su `COD_AYUDA_ASISTIDA_JK3`, para que sea reutilizable en las próximas tareas de este
  formulario.

## Capabilities

### New Capabilities

(ninguna)

### Modified Capabilities

- `mis_manuales/panel-visual-progreso`: el requirement "Listado agrupado por manual, módulo y
  ayuda con indicadores de estado" cambia -- el texto de acción "Abrir"/"Repasar" deja de ser
  puramente visual y pasa a disparar la apertura de la ayuda asistida real. El requirement
  "Cards de manual colapsables..." y el resto de la spec no cambian.

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1125813953-misManuales/eventos/1125813953-FORM_SCRIPTS.js`
  (funciones `armarHtmlAyuda`, `agruparManualesConModulosYAyudas` y el nuevo manejador de click
  sobre el texto de acción).
- **Tools MCP**: ninguna de estructura (no se agrega/modifica ningún control ni columna de
  grilla) -- el cambio es edición directa del evento `FORM_SCRIPTS` ya existente. Se usa
  `compilar_y_previsualizar` al finalizar para regenerar `form.html`.
- **Cambios de BD**: sin cambios de esquema conocidos -- `PROC_GET_MANUALES_USUARIO` ya devuelve
  `COD_AYUDA_ASISTIDA_JK3` por fila (falta solo propagarlo en el JS cliente, que hoy lo descarta
  en `agruparManualesConModulosYAyudas`). Si la investigación del mecanismo de ejecución (ver
  `design.md`) revela que falta algún dato adicional server-side, se documenta ahí antes de
  tocar cualquier SP.
- **Dependencias nuevas**: ninguna conocida todavía -- el mecanismo real para disparar la
  ejecución de una ayuda asistida por código todavía no está identificado (ver `design.md`); si
  la investigación determina que hace falta un webservice/browser no declarado en
  `dependencias/dependencias.json` de este formulario, se linkea con confirmación explícita
  antes de usarlo, no de forma automática.

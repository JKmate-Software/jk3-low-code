## Context

Ver `proposal.md` - Why. `abm/areas_proyectos` usa la misma plantilla base (`COD_PLANTILLA_JK3: 1`)
que `abm/actividades_modelos`, con un único control de texto (`NOMBRE_AREA`, control
`CONTROL_FORM_5463`, no marcado como `REQUERIDO`) sobre la tabla `AREAS_PROYECTOS` (`COD_AREA`
INTEGER PK autogenerado por el trigger `CRE_AREAS_PROYECTOS`, `NOMBRE_AREA` VARCHAR(100)). El
formulario equivalente `abm/actividades_modelos` sí marca su campo análogo (`NOMBRE_ACTIVIDAD`) como
`REQUERIDO`. `AREAS_PROYECTOS` es consumida directamente (sin pasar por webservice/browser propio)
por `abm/administrador_proyectos` en `select_area` y en la columna `COD_AREA_PROYECTO` de
`GRILLA_TAREAS`.

## Goals / Non-Goals

**Goals:**
- Confirmar con una pasada de testing manual/E2E que el ABM funciona de punta a punta (apertura,
  alta, edición, búsqueda, validaciones) y corregir lo que falle.
- Igualar el nivel de validación de `NOMBRE_AREA` al patrón ya usado en `actividades_modelos`
  (campo obligatorio), si el testeo confirma que hoy no lo exige y que debería.

**Non-Goals:**
- No se agregan controles, columnas de grilla ni funcionalidades nuevas al ABM (no es un rediseño).
- No se modifica la estructura de `AREAS_PROYECTOS` (`COD_AREA`/`NOMBRE_AREA` quedan igual) para no
  romper a `abm/administrador_proyectos`.
- No se audita ni se modifica `abm/administrador_proyectos` en este change -- solo se verifica que
  siga funcionando después de los cambios en `areas_proyectos`.

## Decisions

- **Marcar `NOMBRE_AREA` como `REQUERIDO`** en el control `CONTROL_FORM_5463` (vía
  `modificar_control`), igualando el criterio de `actividades_modelos`/`NOMBRE_ACTIVIDAD`. Alternativa
  descartada: dejarlo opcional como está hoy -- se descarta porque permite altas con nombre vacío,
  inconsistente con el resto de los ABM de catálogo del módulo y con lo que pide la tarea #6969
  ("validaciones... correcto").
- **No tocar la tabla `AREAS_PROYECTOS`**: cualquier bug que aparezca durante el testeo se resuelve
  a nivel de control/evento del formulario primero; solo si el testeo demuestra que falta una
  columna o un trigger se evalúa un script en `db-scripts/areas_proyectos/pendientes/`, con
  confirmación del desarrollador antes de aplicarlo.
- **Validar el impacto en `abm/administrador_proyectos` manualmente** (abrir el formulario y
  confirmar que `select_area` y `GRILLA_TAREAS` siguen listando las áreas correctamente) en vez de
  vía `JKMT_DONDE_SE_USA`, porque esa tool busca consumidores de SP/webservice/browser modificados y
  acá el consumidor es un `SELECT` directo contra la tabla, no cubierto por esa búsqueda.

## Risks / Trade-offs

- [Marcar `NOMBRE_AREA` como requerido podría bloquear un flujo externo que hoy inserta áreas con
  nombre vacío] → Mitigación: antes de aplicar el cambio, revisar si hay algún webservice/proceso
  batch que inserte en `AREAS_PROYECTOS` sin `NOMBRE_AREA`; si no aparece ninguno, el cambio es
  seguro.
- [Cualquier ajuste de control/evento no se refleja hasta compilar] → Mitigación: seguir el
  protocolo obligatorio de `compilar_y_previsualizar` después de cada tanda de cambios antes de dar
  por buena una corrección.

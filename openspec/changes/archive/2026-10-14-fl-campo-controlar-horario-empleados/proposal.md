## Why

El cliente pidio que ciertos empleados puntuales queden exceptuados del control de horario
(marcaciones, incumplimientos, horas extras). Hoy no existe en EMPLEADOS ningun campo que permita
marcar esa excepcion, asi que no hay forma de distinguir a esos empleados sin tocar cada proceso a
mano. Este change es el primer paso, acotado, de un cambio mas grande en dos etapas: agrega el
campo base y lo expone en el formulario de Empleados. La segunda etapa (ajustar los
procedures/formularios de importacion y control de horarios y horas extras para que respeten este
campo) queda fuera de este change.

## What Changes

- Nueva columna `CONTROLAR_HORARIO` (SMALLINT, DEFAULT 1 NOT NULL) en la tabla `EMPLEADOS`. Valor
  1 = se controla el horario del empleado, 0 = no se controla. Default 1 para que ningun empleado
  existente cambie de comportamiento.
- Nuevo control checkbox en el formulario `100924739-empleados`, bindeado a `CONTROLAR_HORARIO`,
  titulo "Controlar Horario", ubicado en el mismo panel y con el mismo estilo que los checks
  existentes "Operador Funeraria" (`ES_OPERADOR_FUN`) y "Es Cremador" (`ES_CREMADOR`).

## Capabilities

### New Capabilities
- `empleados/controlar-horario-empleado`: permite marcar por empleado si se le debe controlar el
  horario (campo en EMPLEADOS + check en el formulario de Empleados).

### Modified Capabilities
(ninguna - no se modifica ningun requisito de spec existente)

## Impact

- **Codigo/formulario afectado**: `JK3-ADA/Forms/100924739-empleados/` (formulario Empleados,
  COD_PROCESO_SISTEMA 100924739) - nuevo control checkbox en el panel de datos generales del
  empleado (mismo padre que `ES_OPERADOR_FUN`/`ES_CREMADOR`, `COD_PROCESO_SIST_CONTROL_PADRE:
  10092135`).
- **Tools MCP para el cambio estructural**: `crear_control` (nuevo checkbox) +
  `compilar_y_previsualizar` para regenerar `form.html`/`form.json`.
- **Cambios de BD**: ALTER TABLE sobre `EMPLEADOS` (agrega `CONTROLAR_HORARIO`). Script a dejar en
  `db-scripts/empleados/pendientes/` a la espera de confirmacion explicita del desarrollador antes
  de ejecutarse; no se corre directo contra la base.
- **Dependencias nuevas a declarar en dependencias.json**: ninguna (no se linkea ningun
  webservice/browser/reporte nuevo en este change).
- **Fuera de alcance**: `PROC_GET_HORARIOS_EMPLEADOS`, `PROC_GET_HORARIOS_EMPLEADOS_UPD`,
  `PROC_INSERT_HORARIO_EMPLEADO`, `PROC_UPD_HORARIO_EMPLEADOSS`, `PROC_DEL_HORARIO_EMPLEADO`, y
  cualquier formulario de importacion/control de horarios u horas extras - quedan para un change
  posterior separado, una vez identificados esos formularios (no estan montados en este checkout).

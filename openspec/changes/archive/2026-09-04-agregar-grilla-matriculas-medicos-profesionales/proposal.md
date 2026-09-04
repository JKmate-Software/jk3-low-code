## Why

`MATRICULAS_MEDICOS` ya existe en la base (un profesional puede tener varias matrículas: nacional,
provincial, por especialidad) pero no hay ninguna forma de cargarlas ni consultarlas desde
`abm/profesionales` — no existen SPs, webservices ni controles para esa tabla. Se necesita una
grilla dentro de la ficha del profesional para dar de alta, modificar y dar de baja sus matrículas.

## What Changes

- Agregar una grilla nueva en `abm/profesionales` que liste las matrículas médicas del profesional
  seleccionado (`MATRICULAS_MEDICOS` filtrada por `COD_MEDICO` = profesional actual), con columnas
  Matrícula, Tipo, Provincia y Especialidad.
- CRUD completo sobre esa grilla (alta, modificación y baja), replicando el patrón ya usado en este
  mismo formulario para la grilla de horarios de atención: botones dedicados + modal de
  alta/edición, refresco de la grilla tras cada operación.
- Crear los SPs necesarios (lectura por profesional, alta, modificación, baja) siguiendo el
  contrato `RESULTADO`/`MENSAJE_ERROR` y exponerlos como webservices linkeados al formulario.
- Agregar autonumeración (generador + trigger `BEFORE INSERT`) para `COD_MATRICULA_MEDICO`, que
  hoy no existe.
- Combo de Tipo de matrícula: crear un SP de solo lectura sobre `TIPOS_MATRICULAS_MEDICOS` para
  alimentarlo. La tabla catálogo se deja **vacía** — la carga de datos de prueba queda a cargo del
  desarrollador más adelante, y su ABM de administración es un change aparte.
- Combo de Provincia: reusar `PROC_GET_PROVINCIAS` (catálogo genérico ya existente).
- Combo de Especialidad: reusar el mismo dataset que ya usa el control `especialidad` de este
  formulario (`PROC_GET_ESPECIALIDADES(13)`), sin duplicar lógica.
- **Sin cambios de constraints**: se permite explícitamente que un profesional repita
  tipo+provincia — no se agrega ninguna `UNIQUE` sobre `MATRICULAS_MEDICOS`.

## Capabilities

### New Capabilities
- `profesionales/matriculas-medicos`: alta, modificación, baja y listado de las matrículas médicas
  de un profesional dentro de su ficha en `abm/profesionales`.

### Modified Capabilities
(ninguna — no hay spec previa sincronizada para `abm/profesionales`)

## Impact

- **Código/formulario afectado**: `abm/profesionales` (`COD_PROCESO_SISTEMA` 1000010203) — grilla
  nueva, combos de Tipo/Provincia/Especialidad, botones de alta/modificación/baja y su modal,
  eventos de carga on-select del profesional (junto a `obtenerfechasatencion` en
  `PROFESIONALES_ONSELECTITEM`).
- **Tools MCP para el cambio**: `crear_control` (grilla, combos, botones, contenedor modal),
  `agregar_columna_grilla`, `crear_webservice_desde_procedure`, `linkear_webservice_formulario`,
  `crear_evento_control`/`crear_evento_formulario`, y al final `compilar_y_previsualizar`.
- **Cambios de BD**: sí, DDL pendiente (sin ejecutar todavía, va a `db-scripts/1000010203-profesionales/pendientes/`
  con confirmación explícita antes de aplicarse):
  - Generador + trigger `BEFORE INSERT` para `COD_MATRICULA_MEDICO` en `MATRICULAS_MEDICOS`.
  - SPs nuevos: lectura de matrículas por profesional, alta, modificación, baja, y lectura de
    `TIPOS_MATRICULAS_MEDICOS`.
  - Sin `INSERT` de datos — la tabla `TIPOS_MATRICULAS_MEDICOS` queda vacía a propósito.
- **Dependencias nuevas**: los webservices que se creen deben quedar declarados en
  `JK3-ADA/Forms/1000010203-profesionales/dependencias/dependencias.json`.
- **Explícitamente fuera de alcance**: ABM de administración de `TIPOS_MATRICULAS_MEDICOS` (change
  aparte); cualquier constraint `UNIQUE` sobre `MATRICULAS_MEDICOS` (decisión explícita del
  desarrollador de no restringir tipo+provincia repetidos).

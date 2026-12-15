**Tarea JKmate:** #7119 -- Validar datos de renovación incompletos antes de grabar renovación en actualizacionImporteSolicitudesPlanes
**Ticket JKmate:** #75636 -- Error al renovar contratos de enero 2027

## Why

En `abm/actualizacionImporteSolicitudesPlanes`, Plenitud intentó renovar enero 2027 (unas 3000
configuraciones, 19.306 filas) con "Grabar renovación" y el proceso falló completo con
`validation error for column "CONFIG_CUOTA_PER_RENOVA"."FECHA_RENOVACION", value "*** null ***"`
(`PROC_RENOVAR_CONFIG_USU` línea 96, desde `PROC_GRABAR_ACTPREMAS_SS` línea 143). La causa es una sola
configuración (471917, contrato 25674) sin `FECHA_ULTIMA_RENOVACION`: `PROC_GRABAR_ACTPREMAS_SS` renueva
todo en una transacción, así que un dato incompleto deshace el lote entero y el usuario solo ve un
error técnico, sin saber qué configuración corregir. Además, una configuración sin
`FECHA_PROXIMA_RENOVACION` o sin período no da error: queda sin renovar en silencio.

## What Changes

- Antes de renovar, "Grabar renovación" (`btnGrabarRenovacion`) consulta un SP nuevo de solo lectura,
  `PROC_LIST_CONFIG_RENOV_INCOMP`, que devuelve las configuraciones que se renovarían en la sesión
  y que tienen `FECHA_ULTIMA_RENOVACION`, `FECHA_PROXIMA_RENOVACION`, `PERIODO_RENOVACION` o
  `TIEMPO_PERIODO_CUOTA_RENOV` vacíos, con el motivo de cada una.
- Si devuelve alguna, **no se renueva nada**: se abre un modal nuevo con una grilla que lista esas
  configuraciones (configuración, contrato, cliente, fechas, período y motivo) para que el usuario
  las corrija y vuelva a grabar. Si no devuelve ninguna, la renovación sigue exactamente como hoy.
- No se modifican `PROC_GRABAR_ACTPREMAS_SS`, `PROC_RENOVAR_CONFIG_USU` ni "Grabar cambios"
  (`btnGrabarCambios`, sin renovación).

## Capabilities

### New Capabilities
- `actualizacion_importe_solicitudes_planes/validacion-datos-renovacion`: bloqueo de la renovación
  masiva cuando alguna configuración a renovar tiene datos de renovación incompletos, y listado de
  esas configuraciones al usuario.

### Modified Capabilities
<!-- Ninguna: ninguna spec existente del formulario cubre la grabación con renovación. -->

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1115810223-actualizacionImporteSolicitudesPlanes/`
  (hoy no está montado en esta instancia: hay que tomarlo antes de implementar).
  - Evento existente editado: `click` de `btnGrabarRenovacion` (11158736), para validar antes de llamar
    a `PROC_GRABAR_ACTPREMAS_SS`.
  - `FORM_SCRIPTS` (función nueva de validación y llenado de la grilla).
  - Controles nuevos: `modalRenovIncompletas` (MODAL, hijo de la raíz como los otros modales) con la
    SELGRID `GRILLA_RENOV_INCOMPLETAS` y sus columnas.
- **Tools MCP para el cambio estructural:** `crear_control` (modal y grilla), `agregar_columna_grilla`,
  `crear_webservice_desde_procedure` (webservice `PROC_LIST_CONFIG_RENOV_INCOMP`, linkeado al
  formulario), `crear_evento_formulario` (`SCRIPTS`) o edición del `.js` existente,
  `compilar_y_previsualizar`.
- **Cambios de BD:** un procedure nuevo, `PROC_LIST_CONFIG_RENOV_INCOMP`, de solo lectura
  (`db-scripts/actualizacionImporteSolicitudesPlanes/pendientes/proc_list_config_renov_incomp.sql`).
  Sin cambios de esquema ni de objetos existentes; no hace falta `JKMT_DONDE_SE_USA`.
- **Dependencias nuevas a declarar en dependencias.json:** webservice `PROC_LIST_CONFIG_RENOV_INCOMP`.
- **Despliegue en Plenitud:** el SP y el formulario tienen que subirse juntos.
- **Fuera de alcance:** corregir los datos de la 471917 y de las demás configuraciones incompletas
  (se hace aparte, con `docs/explorations/75636-verificacion-fechas-renovacion.sql`). También la
  renovación por contrato o por categoría (`PROC_RENOVAR_CONTRATO_SS_USU` / `_X_CAT`) y el tope de
  32000 caracteres de `PROC_LLENAR_TABLA_TEMP_FILTRO` en la importación por CSV.

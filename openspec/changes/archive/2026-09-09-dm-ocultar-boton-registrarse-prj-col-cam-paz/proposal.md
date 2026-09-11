## Why

En el formulario `abm/loginclientes`, el botón "Registrarse" permite a cualquier visitante
autogestionar la creación de su cuenta (`/abm/autog_crear_cliente`). Para la instancia del proyecto
`PRJ_COL_CAM_PAZ` ese flujo de autoregistro no debe estar disponible, y hoy el botón se muestra
siempre, sin condicionamiento por proyecto.

## What Changes

- Ocultar el botón "Registrarse" (`BUTTON - #REGISTRARSE`, `COD_PROCESO_SISTEMA_CONTROL` 100013482,
  id DOM `REGISTRARSE`) en `abm/loginclientes` cuando el precompilador `PRJ_COL_CAM_PAZ` está activo,
  siguiendo el mismo patrón condicional por proyecto que ya usa el evento `FORM_ONLOAD` de este
  formulario para `PRJ_PULLMED`, `PRJ_DESCANSO`, `PRJ_ECUADOR` y `PRJ_COLOMBIA`.
- No se modifica el evento `REGISTRARSE_CLICK` ni se agrega ninguna otra restricción de acceso: al
  no haber otra vía de entrada a `/abm/autog_crear_cliente` desde este formulario, ocultar el botón
  alcanza para el objetivo.

## Capabilities

### New Capabilities
- `loginclientes/registro-condicionado-por-proyecto`: visibilidad del botón "Registrarse" del login
  de clientes, condicionada a la existencia de precompiladores de proyecto (hoy: ocultarlo si existe
  `PRJ_COL_CAM_PAZ`).

### Modified Capabilities
(ninguna — no existe una capability previa para este formulario en `openspec/specs/`)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1004711259-loginclientes/eventos/1004711259-FORM_ONLOAD.js`
  (evento de formulario ya existente).
- **Tools MCP para el cambio estructural**: ninguna — es una edición directa del `.js` de un evento
  ya existente, no un cambio estructural (no toca `form.json`/`form.html`, no requiere
  `crear_evento_formulario` ni `compilar_y_previsualizar`).
- **Cambios de BD**: sin cambios de esquema. No se crea/altera tabla, procedure, vista, trigger ni
  índice, y no hay INSERT directo.
- **Dependencias nuevas**: ninguna — no se agrega ni modifica ningún webservice/browser/reporte, por
  lo que `dependencias/dependencias.json` no requiere cambios.

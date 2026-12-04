## Why

En `abm/crm_cotizacion_productos` se puede cotizar con un titular (primer integrante) menor de edad, lo que no
corresponde: el titular de un contrato tiene que ser mayor de una edad mínima, y esa edad tiene que poder ajustarse
por cliente sin tocar código. Además, con `PRJ_ROVIEDO`, si no se elige sucursal el cotizar falla con un error
técnico ("Input string was not in a correct format") en lugar de pedirle al usuario que la seleccione.

## What Changes

- Nueva macro `CRMEDADTIT` en `CONFIGURACION_GENERAL` (`MOD_VENTAS`, tipo Entero, valor inicial 18): edad mínima
  del titular para cotizar. Vacía o en 0 = sin validación.
- La macro se declara como requisito (`PROC_SIST_REQUISITOS`) del proceso 111741626 para que llegue precargada en
  `requisitos.CRMEDADTIT`.
- Al presionar **Cotizar** (`btn_cotizar` → `validarDatosCotizacion()`), para todos los clientes: si la edad del
  primer integrante es menor que `CRMEDADTIT`, se muestra
  `BSAlert("El titular no puede ser menor de {N} años.")` y no se cotiza.
- Solo con `PRJ_ROVIEDO`: si no hay sucursal elegida en `selSucursal`, se muestra
  `BSAlert("Seleccione una sucursal.")` y no se cotiza.
- Hardening: los tres armados de `COD_SUCURSAL` en `cotizar()` (`ws_crm_listar_planes` y los dos
  `ws_crm_cotizar`) envían `undefined` también cuando `selSucursal` devuelve `null`.

## Capabilities

### New Capabilities
- `crm_cotizacion_productos/validaciones-previas-cotizar`: validaciones que bloquean el cotizar en
  `abm/crm_cotizacion_productos` (edad mínima del titular configurable por macro y sucursal obligatoria con
  `PRJ_ROVIEDO`).

### Modified Capabilities
(ninguna — `visibilidad-select-sucursal-por-prj` y `plantilla-segun-sucursal` no cambian sus requisitos)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/111741626-crm_cotizacion_productos/eventos/111741626-FORM_SCRIPTS.js`
  (`validarDatosCotizacion()` y `cotizar()`). Evento existente: se edita el `.js` directamente.
- **Tools MCP**: ninguna estructural (sin controles, columnas ni eventos nuevos); `compilar_y_previsualizar` al
  terminar.
- **BD**: sin cambios de esquema. Un `INSERT` de catálogo en `CONFIGURACION_GENERAL`
  (`db-scripts/crm_cotizacion_productos/pendientes/dm-crm-edad-titular-01-macro-crmedadtit.sql`) y el alta del
  requisito `CRMEDADTIT` del proceso 111741626 en `PROC_SIST_REQUISITOS` desde el IDE JK3 (ver design.md).
- **Dependencias nuevas**: ninguna (no hay webservices nuevos; `dependencias.json` sin cambios).
- **Otros clientes**: la validación de edad aplica a todas las bases donde exista la macro con valor > 0; en las
  bases sin la macro/requisito el formulario sigue igual. `ws_crm_cotizar` (compartido con `crm_cotizar_ss`) no se
  toca.

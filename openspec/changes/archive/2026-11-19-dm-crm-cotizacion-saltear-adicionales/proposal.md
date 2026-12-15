## Why

En `abm/crm_cotizacion_productos`, el botón "Seleccionar" de cada plan cotizado solo navega a
`abm/crm_cotizacion_adicionales`, y solo si la macro `CRMPLNADI` está activa. Con la macro apagada el botón no
hace nada y la venta queda trabada: no hay forma de pasar a `abm/crm_paso3`. La macro debería servir para saltear
el paso de adicionales, no para cortar el flujo.

## What Changes

- `seleccionarPlan(cod_configuracion)` en `crm_cotizacion_productos`: con `CRMPLNADI` apagada, carga en sesión
  `planSeleccionado` y `grupoFamiliarDatos` (los mismos datos que hoy carga `guardarSesiones()` de
  `crm_cotizacion_adicionales`) y navega a `/abm/crm_paso3`.
- Con `CRMPLNADI` activa, el comportamiento no cambia: navega a `crm_cotizacion_adicionales`.
- Se linkea el webservice existente `PROC_GET_DATOS_CONFIG_CRM` al formulario `crm_cotizacion_productos`.

## Capabilities

### New Capabilities
- `crm_cotizacion_productos/seleccion-plan-segun-adicionales`: a dónde lleva la selección de un plan cotizado
  según la macro `CRMPLNADI` y qué datos deja en sesión para `crm_paso3`.

### Modified Capabilities
(ninguna)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/111741626-crm_cotizacion_productos/eventos/111741626-FORM_SCRIPTS.js`
  (función `seleccionarPlan` y una función nueva para guardar la sesión). Hoy el formulario no está montado: hay
  que tomarlo en el IDE antes de editar. `crm_cotizacion_adicionales` (111741664) y `crm_paso3` (1002011661) no se
  tocan.
- **Tools MCP**: `linkear_webservice_formulario` (webservice `PROC_GET_DATOS_CONFIG_CRM`, código 111741820, al
  formulario 111741626); edición del evento existente FORM_SCRIPTS sobre el `.js` montado (o
  `crear_evento_formulario` con el código completo); `compilar_y_previsualizar`.
- **Base de datos**: sin cambios de esquema ni de datos. No se modifica ningún SP ni webservice; solo se linkea uno
  existente.
- **Dependencias nuevas** (`dependencias/dependencias.json`): `PROC_GET_DATOS_CONFIG_CRM`.
- **Contrato con `crm_paso3`**: paso3 lee `planSeleccionado` (`FORM_SCRIPTS.js:1521`) y `grupoFamiliarDatos`
  (`:1875`). Las dos variables tienen que tener la misma forma que las que arma adicionales.

## Why

En la ficha `abm/crm_facturacion` (paso "Facturacion" del stepper de alta de contrato), el
combo Comercializadora (`COD_COMERCIALIZADORA`) siempre arranca vacio: el usuario tiene que
elegirlo a mano en cada contrato, aunque en la practica casi todos los contratos usan la misma
comercializadora por defecto. Se pide precargarlo automaticamente desde una macro de
configuracion general, para reducir un paso manual repetitivo sin sacarle al usuario la
posibilidad de cambiarlo si corresponde otra comercializadora.

## What Changes

- Al cargar `abm/crm_facturacion`, si la macro `CRMCOMERDF` (tabla `CONFIGURACION_GENERAL`,
  via el webservice `PROC_GET_CONFIG_GENERAL_X_MACRO`) tiene un `VALOR_ENTERO` cargado, el combo
  Comercializadora se preselecciona con esa comercializadora (codigo + nombre, resueltos via el
  webservice `ws_comercializadora_x_cod`).
- Si la macro no tiene valor (`VALOR_ENTERO` null) o no devuelve filas, el combo queda vacio,
  igual que el comportamiento actual - no se inventa ningun default.
- Una seleccion manual del usuario nunca se pisa: la precarga solo actua si el campo esta vacio
  al momento de ejecutarse (onLoad).
- Se vinculan al formulario los webservices `PROC_GET_CONFIG_GENERAL_X_MACRO` y
  `ws_comercializadora_x_cod` (ambos ya existen en el catalogo general, no se crea ninguno
  nuevo).

## Capabilities

### New Capabilities
- `crm_facturacion/comercializadora-por-defecto`: precarga automatica y condicional del combo
  Comercializadora en el paso de Facturacion del alta de contrato CRM, a partir de una macro de
  configuracion general.

### Modified Capabilities
(ninguna - no existe spec previo para `crm_facturacion` en este repo)

## Impact

- **Codigo/formulario afectado**: `abm/crm_facturacion` (COD_PROCESO_SISTEMA 111741614) -
  evento `FORM_SCRIPTS` (nueva funcion `precargarComercializadoraPorDefecto`) y evento
  `FORM_ONLOAD` (agregar el llamado a esa funcion, junto a `obtenerDatosTitular()`). Control
  afectado: SELECT AJAX id `COD_COMERCIALIZADORA` (COD_PROCESO_SISTEMA_CONTROL 1117411946).
- **Tools MCP para el cambio estructural**: `linkear_webservice_formulario` (para vincular
  `PROC_GET_CONFIG_GENERAL_X_MACRO` y `ws_comercializadora_x_cod` a `abm/crm_facturacion`) y la
  tool que corresponda para editar el codigo de los eventos `FORM_SCRIPTS`/`FORM_ONLOAD` del IDE
  JK3.
- **Cambios de BD**: sin cambios de esquema. No se crea ni modifica ningun procedure, tabla,
  vista, trigger ni indice - se reusan `PROC_GET_CONFIG_GENERAL_X_MACRO` y
  `ws_comercializadora_x_cod`, ya existentes. Depende de que la macro `CRMCOMERDF` este cargada
  en `CONFIGURACION_GENERAL` para este cliente (dato de configuracion, no de esquema).
- **Dependencias nuevas a declarar en dependencias.json**: `PROC_GET_CONFIG_GENERAL_X_MACRO` y
  `ws_comercializadora_x_cod` como webservices usados por `abm/crm_facturacion` (hoy no figuran
  entre sus dependencias).
- **Trazabilidad**: Tarea JKmate #5877 - "Precargar Comercializadora por defecto en ficha
  crm_facturacion (CRM nuevo) (macro CRMCOMERDF)". Ticket #74466 mencionado por quien pidio la
  tarea, no localizado en el sistema de tickets JKmate al consultarlo - se deja solo como
  referencia.

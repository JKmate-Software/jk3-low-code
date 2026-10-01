**Tarea JKmate:** #6208 -- ABM Artículos: valor por defecto 0 en "Importe base comisión"

## Why

En el ABM Artículos (`abm/articulos`), Oasis de Paz (OASIS NORTE SA) reporta que al guardar un artículo nuevo
el sistema exige cargar a mano "Importe Base Comisión" (`IMPORTE_BASE_COMISION`), aunque el valor habitual es
0. La validación de `FORM_SCRIPTS` bloquea el guardado con "Debe ingresar un importe base comisión." si el campo
está vacío, y el campo llega vacío al alta.

Hoy `FORM_ONLOADRECORD` ya intenta setear `IMPORTE_BASE_COMISION = 0` en la rama `row == null`, pero el valor no
sobrevive al alta. En cambio `DIAS_HABILITADOS`, que tiene el mismo tipo de validación, se inicializa en
`FORM_ONAFTERNEWRECORD` (`'LMIJVSD'`) y no presenta el problema: ese es el punto confiable para los defaults del
alta.

## What Changes

- Al crear un artículo nuevo (`FORM_ONAFTERNEWRECORD`), "Importe Base Comisión" se inicializa en `0`, de modo
  que se pueda guardar sin cargarlo manualmente.
- Al guardar (alta o modificación), si "Importe Base Comisión" quedó vacío se completa con `0` en todas las
  agrupaciones, en lugar de mostrar "Debe ingresar un importe base comisión." (que solo existía en `Bienes de
  cambio` y `Servicios`) o de fallar en la base con `NULL` (resto de agrupaciones, p. ej. `PARCELAS`). No se
  cambia el valor de artículos ya existentes.

## Capabilities

### New Capabilities
- `articulos/importe-base-comision`: valor por defecto de "Importe Base Comisión" al dar de alta un artículo en
  el ABM Artículos.

### Modified Capabilities
_(ninguna)_

## Impact

- **Código/formulario afectado:** `JK3-ADA/Forms/1111111731-articulos/eventos/1111111731-FORM_ONAFTERNEWRECORD.js`
  y `JK3-ADA/Forms/1111111731-articulos/eventos/1111111731-FORM_SCRIPTS.js` (`verificarCampos()`, usada por
  `FORM_ONBEFOREINSERTRECORD` y `FORM_ONBEFOREUPDATERECORD`); eventos de formulario existentes, se edita el `.js`
  directamente. Control `IMPORTE_BASE_COMISION`
  (`COD_PROCESO_SISTEMA_CONTROL` 10039150) sin cambios estructurales.
- **Tools MCP:** ninguna de estructura (no se crean/modifican controles ni eventos nuevos); solo
  `compilar_y_previsualizar` tras editar el evento.
- **Base de datos:** sin cambios de esquema. `ARTICULOS.IMPORTE_BASE_COMISION` ya es `NOT NULL` con dominio
  `DEFAULT 0`; en DESARROLLO no hay registros con valor nulo (0 de 2523).
- **Dependencias nuevas en `dependencias.json`:** ninguna.
- **Alcance multi-cliente:** el cambio aplica a todas las instalaciones (el default 0 coincide con el default
  de la columna en BD), no solo a Oasis.

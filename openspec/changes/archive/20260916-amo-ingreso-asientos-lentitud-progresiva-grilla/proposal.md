## Why

En el formulario `ingreso_asientos`, cada alta de fila en `GRILLA_DET_ASIENTOS` repinta todas las
filas ya cargadas, y el evento `ONPINTARCELDA` vuelve a pedirle al servidor la descripción de
CUENTA/PROVEEDOR/EMPLEADO/CLIENTE de cada fila repintada con una llamada síncrona y bloqueante. El
tiempo de alta de una fila nueva crece con la cantidad de filas ya cargadas (de segundos a minutos
al llegar a la fila 10), porque esas descripciones ya están guardadas en `data[fila]` y no hacía
falta volver a pedirlas.

## What Changes

- Modificar el evento `ONPINTARCELDA` de `GRILLA_DET_ASIENTOS` para que, en las 4 ramas
  (CUENTA, PROVEEDOR, EMPLEADO, CLIENTE), devuelva `data[fila].<CAMPO>` en vez de invocar
  `getDescripcionCodCuenta/Proveedor/Empleado/Cliente` en cada repintado.
- No se tocan `getDescripcionCodCuenta/Proveedor/Empleado/Cliente` ni `completarGrillaDetAsientos`
  (siguen resolviendo la descripción una sola vez al cargar un asiento existente).

## Capabilities

### New Capabilities
- `ingreso_asientos/rendimiento-alta-fila-grilla-detalle`: el tiempo de alta de una fila nueva en
  `GRILLA_DET_ASIENTOS` se mantiene estable y no crece con la cantidad de filas ya cargadas, porque
  el repintado de celdas usa la descripción ya guardada en la fila en vez de volver a consultarla.

### Modified Capabilities
(ninguna — no existe spec previo para este formulario)

## Impact

- **Código/formulario afectado**: `1002011628-ingreso_asientos` (código de proceso de sistema
  `100202295`), evento de columna de grilla
  `eventos/1002011628-100202295-GRILLA_DET_ASIENTOS_ONPINTARCELDA.js`. Sin cambios en
  `eventos/1002011628-FORM_SCRIPTS.js` (`getDescripcionCod*`, `completarGrillaDetAsientos`) ni en
  los eventos `CLICKBUSCAR` de las columnas CUENTA/PROVEEDOR/EMPLEADO/CLIENTE.
- **Tools MCP**: ninguna tool de estructura (`crear_control`/`modificar_control`/etc.) — el cambio
  es únicamente código JS de un evento de columna de grilla ya existente
  (`ONPINTARCELDA`), que se edita directamente en `eventos/` según la regla del repo para eventos
  ya creados. No aplica `compilar_y_previsualizar` porque no cambia `form.json`/`form.html`.
- **Cambios de BD**: sin cambios de esquema. No hay DDL ni INSERT en este change.
- **Dependencias**: sin dependencias nuevas — no se agrega ni se quita ningún
  webservice/browser/reporte del formulario.

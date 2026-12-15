**Tarea JKmate:** #6010 -- Etiqueta RTN para PRJ_HONDURAS y no bloquear Domicilio Retiro en Datos del Difunto - llamada_dat_per

## Why

En el formulario `abm/llamada_dat_per`, el label del campo de documento fiscal no contempla
`PRJ_HONDURAS` (cae en el default "RUC" en vez de "RTN"), y el campo Domicilio Retiro se bloquea
indebidamente cuando se selecciona un cliente en la solapa "Datos del Difunto", impidiendo
completarlo u modificarlo. Pedido directo del desarrollador (tarea JK3 #6010, sin ticket asociado).

## What Changes

- Agregar la rama `PRJ_HONDURAS` -> "RTN" a la lógica que arma los labels `#lblRucCli` y
  `#lblRucSol` (documento fiscal del cliente y del solicitante), respetando el sufijo `" *"`
  cuando el campo es requerido, igual que las variantes existentes de PRJ_MEXICO/PRJ_ARGENTINA/
  PRJ_COLOMBIA.
- Quitar el campo Domicilio Retiro (`#txtDomRetFin`) del arreglo de IDs que bloquea la función
  `bloquearCamposExtinto()`, para que quede siempre habilitado/editable en la solapa "Datos del
  Difunto", sin importar si se seleccionó un cliente o no. El resto de los campos que esa función
  bloquea no cambia.

## Capabilities

### New Capabilities
- `llamada_dat_per/etiqueta-documento-fiscal-honduras`: label del documento fiscal (RTN) para
  PRJ_HONDURAS en los campos de cliente y solicitante.
- `llamada_dat_per/domicilio-retiro-editable`: Domicilio Retiro queda siempre editable en la
  solapa "Datos del Difunto", independientemente de la selección de cliente.

### Modified Capabilities
(ninguna -- no hay specs existentes para `llamada_dat_per`)

## Impact

- Código/formulario afectado: `abm/llamada_dat_per` (codProceso `100384994`), eventos
  `eventos/100384994-FORM_ONLOAD.js` (bloques `existePrecompilador` para `#lblRucCli`/`#lblRucSol`,
  líneas ~97-124) y `eventos/100384994-FORM_SCRIPTS.js` (función `bloquearCamposExtinto()`,
  ~línea 2197).
- Tools MCP: ninguna de estructura -- el cambio es edición directa de JS de eventos ya existentes
  (permitido por `CLAUDE.md`), sin altas/bajas de controles ni columnas de grilla.
- Cambios de BD: sin cambios de esquema.
- Dependencias nuevas: ninguna (no se agrega webservice/browser/reporte nuevo).

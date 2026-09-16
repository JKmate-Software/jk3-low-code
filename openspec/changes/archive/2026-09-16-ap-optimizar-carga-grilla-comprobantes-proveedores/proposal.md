## Why

En el formulario `ver_comprobantes_proveedores` (1002011707), al filtrar la grilla de comprobantes el
evento `FILTRAR_CLICK` ejecuta una llamada síncrona adicional a `getPDFXMLCompProv` por cada fila
devuelta, solo para saber si existe PDF/XML disponible y decidir si mostrar los botones "Ver PDF"/"Ver
XML". Con grillas de más de 50 registros esto implica decenas de round-trips seriales y bloqueantes,
haciendo que la carga de la grilla tarde varios segundos. El dato que se busca (si `PDF`/`XML` son
`NOT NULL`) ya está disponible en la misma tabla `COMPROBANTES_PROVEEDORES` que la consulta principal
(`getComprobanteProveedorXFiltrado` / `PROC_GET_COMP_PROVEEDORES_FIL`) ya recorre.

## What Changes

- `PROC_GET_COMP_PROVEEDORES_FIL` agrega dos columnas de salida nuevas, `TIENE_PDF` y `TIENE_XML`
  (flags `SMALLINT`, `1`/`0`), calculadas con `CASE WHEN CP.PDF/XML IS NOT NULL THEN 1 ELSE 0 END`
  sobre la misma fila de `COMPROBANTES_PROVEEDORES` que ya lee.
- El evento `FILTRAR_CLICK` del formulario elimina el loop que llama a `getPDFXMLCompProv` por cada
  fila del resultado, y arma las columnas `VER_PDF`/`VER_XML` de la grilla directamente a partir de
  `resultados[i].TIENE_PDF` / `resultados[i].TIENE_XML`.
- Las funciones `verArchivoPDF`/`verArchivoXML` (invocadas al hacer click en un botón puntual, una
  fila a la vez) no cambian — siguen llamando a `getPDFXMLCompProv` bajo demanda, que es el uso
  correcto de esa llamada.
- Sin cambios visibles para el usuario final: la grilla se ve y se comporta igual, solo carga más
  rápido.

## Capabilities

### New Capabilities
- `ver_comprobantes_proveedores/carga-optimizada-adjuntos-grilla`: la grilla de comprobantes de
  proveedores muestra la disponibilidad de PDF/XML de cada fila sin ejecutar una consulta adicional
  por fila durante el filtrado.

### Modified Capabilities
(ninguna — `busqueda-cuit-proveedor`, la única capability ya documentada de este formulario, no
cambia sus requisitos)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1002011707-ver_comprobantes_proveedores/eventos/1002011707-100203817-FILTRAR_CLICK.js`
  (elimina el loop de llamadas a `getPDFXMLCompProv`, líneas 96-122 del bloque `for`).
- **Tools MCP para el cambio estructural**: ninguna — no se agregan/modifican controles ni columnas
  de grilla; `VER_PDF`/`VER_XML` ya existen como columnas de `GRILLA_COMP_PROV` y solo cambia el
  origen del dato que las llena (de una llamada aparte a un campo ya presente en `resultados[i]`).
- **Cambios de BD**: `ALTER PROCEDURE PROC_GET_COMP_PROVEEDORES_FIL` — agrega `TIENE_PDF`,
  `TIENE_XML` a `RETURNS`. Cambio aditivo (agrega columnas de salida, no quita ni renombra
  parámetros/campos existentes). Validado con `JKMT_DONDE_SE_USA('PROC_GET_COMP_PROVEEDORES_FIL',
  NULL, NULL, NULL)`: el único consumidor es `getComprobanteProveedorXFiltrado` desde este mismo
  formulario/evento (`FILTRAR_CLICK`) — riesgo BAJO, sin otros formularios/webservices/reportes
  afectados.
- **Dependencias nuevas a declarar**: ninguna — `getComprobanteProveedorXFiltrado` ya está declarado
  en `dependencias/dependencias.json`; `getPDFXMLCompProv` sigue en uso (desde `verArchivoPDF`/
  `verArchivoXML`) pero su falta de declaración en `dependencias.json` es preexistente y no forma
  parte del alcance de este change.

## Why

En la instancia HONDURAS, los tres formularios del circuito de compras (`ordenescompra`,
`generar_orden_compra`, `recepcion_mercaderia`) dejaron de abrir el reporte del comprobante al
terminar de grabar: el usuario confirma la operación, la pantalla vuelve a `circuitosposibles` y el
visor de Stimulsoft nunca aparece. No hay mensaje de error, así que el operador no tiene forma de
saber que la impresión se perdió.

La causa es una condición de carrera introducida por la librería de plataforma: `ReporteJKMT.stimulsoft()`
(`api/cReporteJKMT.js:5`) pasó a ser `async` y hace `await this.callWebServiceReport("getreportexnombre", ...)`
para resolver `ES_PDF` **antes** de ejecutar `window.open(url)`. Los formularios la invocan sin
`await` y navegan con `location.href` en la línea siguiente, así que la página se va antes de que la
promesa resuelva y `window.open()` no llega a ejecutarse nunca.

## What Changes

- En los 5 puntos del circuito donde hoy conviven `ReporteJKMT.stimulsoft(...)` y un
  `location.href` inmediato, la navegación pasa a encadenarse a la promesa que ya devuelve
  `stimulsoft()` mediante `.then(fn, fn)`, de modo que el redirect ocurra recién cuando el visor ya
  se abrió (o cuando falló).
- El bloque de navegación se extrae a una función auxiliar camelCase declarada en el `FORM_SCRIPTS`
  de cada formulario; los eventos de botón pasan a invocarla como handler en vez de llevar la lógica
  inline.
- No cambia la funcionalidad observable en el caso feliz más allá de que el reporte efectivamente se
  abra: el usuario sigue terminando en `/abm/circuitosposibles` con los mismos parámetros
  `VCODPERFIL`/`VDESPERFIL`.
- Comportamiento nuevo en el caso de error: si el reporte falla, el usuario igual vuelve a
  `circuitosposibles` en vez de quedarse con el formulario colgado. Hoy eso no está garantizado.
- No es **BREAKING**: no cambia ninguna firma de webservice, ni parámetros de reporte, ni estructura
  de controles.

### Por qué no es un problema de datos ni de configuración

Se descartó con evidencia real contra la instancia HONDURAS antes de escribir esta propuesta:

- `PROC_GET_FORMATO_COMPROBANTE(NULL, NULL, NULL, 155097, NULL, ...)` sobre la última orden real
  (`COD_COMPROBANTE_PROVEEDOR` 155097, talonario 204, `COD_TIPO_COMPROBANTE` 110 "ORDEN DE COMPRA")
  devuelve `REPORTE_JK3 = 'ReporteNotaPedido'`,
  `JSON_PARAMETROS = {"COD_COMPROBANTE_PROVEEDOR_ING": 155097, "COD_EMPRESA_ENTRADA": 5}` y
  `RESULTADO = 1`.
- `ReporteNotaPedido` (`COD_REPORTE_WEB` 1002023) existe, está `ACTIVO = 1`, tiene el `.mrt` cargado
  (93302 bytes) y sus dos datasets activos: `getDatosCompProv` (DATASET_SQL sobre
  `PROC_GETDATOS_COMP_PROV`) y `PROC_GET_EMPRESA_REPORT`. `PROC_GETDATOS_COMP_PROV(155097)` devuelve
  datos.
- `getreportexnombre` responde correctamente:
  `PROC_GET_REPORTE_WEB_X_NOMBRE('ReporteNotaPedido', NULL)` → `ES_PDF = 0`.
- No existe ninguna rama `PRJ_HONDURAS` en el JS de estos tres formularios: HONDURAS corre el camino
  genérico, así que no es un tema de precompilador.

## Capabilities

### New Capabilities

- `ordenescompra/impresion-comprobante-generado`: apertura del reporte del comprobante de proveedor
  al terminar de grabar una orden de compra o una nota de pedido, y retorno a `circuitosposibles`.
- `generar_orden_compra/impresion-orden-compra-generada`: apertura del reporte de la orden de compra
  generada desde el modal de observaciones (tanto al aceptar como al cancelar), y retorno a
  `circuitosposibles`.
- `recepcion_mercaderia/impresion-orden-compra-recepcionada`: apertura del reporte `ReporteNotaPedido`
  al generar la recepción de mercadería, y retorno a `circuitosposibles`.

### Modified Capabilities

Ninguna: los tres formularios no tienen specs previas bajo `openspec/specs/`.

## Impact

### Código / formularios afectados (ruta completa)

| # | Formulario | Archivo | `stimulsoft` | `location.href` |
|---|---|---|---|---|
| 1 | `JK3-ADA/Forms/1002011537-ordenescompra` | `eventos/1002011537-FORM_SCRIPTS.js` (función `continuarGuardarOrdenCompra`) | 1611 | 1665 |
| 2 | `JK3-ADA/Forms/1002011537-ordenescompra` | `eventos/1002011537-FORM_SCRIPTS.js` (función `imprimirComprobante`) | 1889 | 1893 |
| 3 | `JK3-ADA/Forms/1002011641-generar_orden_compra` | `eventos/1002011641-100202461-BTNACEPTAR_CLICK.js` | 58 | 63 |
| 4 | `JK3-ADA/Forms/1002011641-generar_orden_compra` | `eventos/1002011641-100202462-BTNCANCELAR_CLICK.js` | 36 | 41 |
| 5 | `JK3-ADA/Forms/1002011643-recepcion_mercaderia` | `eventos/1002011643-100202447-BTNGENERARORDENCOMPRA_CLICK.js` | 20 | 26 |

Además se agrega la función auxiliar de navegación en el `FORM_SCRIPTS` de los formularios que hoy
tienen el redirect inline dentro del evento del botón:
`JK3-ADA/Forms/1002011641-generar_orden_compra/eventos/1002011641-FORM_SCRIPTS.js` y
`JK3-ADA/Forms/1002011643-recepcion_mercaderia/eventos/1002011643-FORM_SCRIPTS.js`.

### Tools MCP para el cambio estructural

Ninguna. Los 5 puntos son eventos **ya existentes**, así que se edita directamente el `.js` en
`eventos/` de cada formulario (no se crea ni se modifica ningún control, columna de grilla ni evento
nuevo). No se usan `crear_control` / `modificar_control` / `crear_evento_*`.

Sí aplica el protocolo obligatorio de compilación: `compilar_y_previsualizar` por cada formulario
tocado, esperando `exitoso: true`. Son tres formularios, o sea tres compilaciones independientes.

### Cambios de BD

Sin cambios de esquema. No hay DDL ni `INSERT`: no se crea ni modifica ninguna tabla, procedure,
vista, trigger ni índice, así que este change no genera ningún script en `db-scripts/`.

### Dependencias nuevas a declarar en `dependencias.json`

Ninguna. No se incorpora ningún webservice, browser ni reporte nuevo: `ReporteJKMT` es una API
cliente de plataforma (no una dependencia declarable) y `ReporteNotaPedido` /
`PROC_GET_FORMATO_COMPROBANTE` ya se usaban antes de este change.

### Fuera de alcance

- `JK3-ADA/Forms/1002011643-recepcion_mercaderia/eventos/1002011643-FORM_SCRIPTS.js:669` también
  llama a `ReporteJKMT.stimulsoft` pero **no** redirige después: no está afectado por esta causa y no
  debe tocarse.
- `api/cReporteJKMT.js` es read-only (librería de plataforma, permisos `-r--r--r--`). Corregir la
  condición de carrera dentro de la librería impactaría a todos los clientes de JK3, no solo a
  HONDURAS: queda fuera de este change, se corrige del lado del consumidor.
- En `1002011641-100202461-BTNACEPTAR_CLICK.js:33-44` la rama "el talonario no tiene formato de
  impresión web configurado" avisa con `BSAlert` pero no corta el flujo (no hay `return` ni `else`),
  así que igual sigue al `getFormatoImpresion`. Es un defecto distinto, preexistente y no relacionado
  con la condición de carrera: se deja anotado pero no se corrige acá.

**Tarea JKmate:** #5987 -- Salidas Funeraria: mostrar OBSERVACIONES_DEST_FINAL como fila adicional en el listado del dia

## Why

El listado de salidas del día (`#salidasFunTV`, formulario `1125813951-salidasFuneraria`) no
muestra las observaciones de destino final de cada servicio, pese a que `SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL`
ya se carga en el formulario `100384967-funeraria_des_fin` (ver change
`fl-panel-observaciones-destino-final`, tarea #5986). Sin esa información visible en el dashboard TV,
el operador que despacha la salida no tiene forma de ver instrucciones puntuales (ej. coordinación
con portero, acceso lateral) sin abrir el registro del servicio.

## What Changes

- `PROC_GET_SALIDAS_FUN_DIA` agrega la columna de salida `OBSERVACIONES_DEST_FINAL` (texto), leída
  de `SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL` en ambos branches del `UNION ALL` (Cierre y Sin
  coordinación).
- En `eventos/1125813951-FORM_SCRIPTS.js`, función `sfPintarFilas`: cuando `OBSERVACIONES_DEST_FINAL`
  viene con contenido, se agrega debajo de la fila principal (`.sf-fila-grid.sf-fila`) una fila
  adicional con ese texto, en una tipografía más chica que el resto del listado. Si el campo viene
  vacío o nulo, no se agrega ninguna fila extra (sin renglón en blanco).

## Capabilities

### New Capabilities
- `salidas_funeraria/observaciones-destino-final-listado-dia`: muestra, debajo de cada fila del
  listado de salidas del día, las observaciones de destino final del servicio cuando existen.

### Modified Capabilities
(ninguna -- las capabilities existentes de `salidas_funeraria` (orden agrupado, navegación de
fecha, resaltado de próximas a partir, layout responsive de 5 columnas) no cambian su
comportamiento: la fila de observaciones es informativa y adicional, no altera ninguna de esas
reglas ya especificadas.)

## Impact

- **Formulario afectado**: `JK3-ADA/Forms/1125813951-salidasFuneraria/` (proceso
  `abm/salidasFuneraria`), control `CONTROL_FORM_11258207` (contenedor `#sfFilas`).
- **Tools MCP para el cambio estructural**: ninguna -- no se agrega ni modifica ningún control del
  formulario, solo cambia el HTML que arma `sfPintarFilas` dentro del control ya existente. No
  aplica `compilar_y_previsualizar` para el `form.json`/`form.html` (no hay cambio estructural), pero
  sí conviene usarlo para revalidar la vista previa del dashboard después de editar el JS.
- **JS de evento a editar directamente** (evento ya existente, no se crea uno nuevo):
  `eventos/1125813951-FORM_SCRIPTS.js`, función `sfPintarFilas`.
- **Cambios de BD**: `PROC_GET_SALIDAS_FUN_DIA` (procedure ya existente) agrega una columna de
  salida nueva (`OBSERVACIONES_DEST_FINAL`) -- ver `db-scripts/salidas_funeraria/pendientes/` para el
  script de modificación. La columna origen `SERVICIO_SEPELIO.OBSERVACIONES_DEST_FINAL` ya existe
  (BLOB SUB_TYPE TEXT), verificada contra la base real.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna -- `PROC_GET_SALIDAS_FUN_DIA` ya
  está linkeado al formulario como webservice.
- **Consumidores existentes de `PROC_GET_SALIDAS_FUN_DIA`** (`JKMT_DONDE_SE_USA`, verificado contra
  la base real): un único consumidor, el propio `abm/salidasFuneraria` / `FORM_SCRIPTS` que este
  change ya modifica. Riesgo **BAJO** (agregar columna de salida nueva no rompe ningún consumidor
  existente).

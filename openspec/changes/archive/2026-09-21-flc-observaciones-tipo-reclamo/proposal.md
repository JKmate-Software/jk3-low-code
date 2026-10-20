## Why

En el asistente de `abm/ingreso_reclamo`, las tarjetas de "tipo" (nivel 1, función
`crearListadoTiposReclamos`) muestran literalmente el texto `"undefined"` junto al título de cada
tarjeta. La causa es que el JS concatena `resultados[i].OBSERVACIONES` sin ningún resguardo, pero el
procedure que alimenta esa función (`PROC_GET_TIPO_CAT_MENSAJE_X_COD`, detrás del webservice
`getTipoCategoriaFormReclamos`) nunca selecciona esa columna de `TIPOS_CATEGORIAS_MENSAJES` — el campo
llega siempre `undefined` en JS, sin importar si tiene dato cargado en la base o no. El síntoma es más
visible en tipos sin `ICONO` cargado (ej. "Gestión Ticket"), porque no hay imagen que lo disimule.

En vez de solo sacar la referencia rota (lo que dejaría el campo permanentemente inutilizable), este
change destraba el camino completo para que `OBSERVACIONES` sea funcional: si algún día se carga texto
para un tipo, se tiene que ver en su tarjeta, igual que ya pasa con campos equivalentes en categorías y
subcategorías.

## What Changes

- Modificar el stored procedure `PROC_GET_TIPO_CAT_MENSAJE_X_COD` para que también seleccione
  `T.OBSERVACIONES` (agregado a `SELECT`, `GROUP BY` y a los parámetros de salida `INTO`), sin tocar
  el resto de su lógica (mismo join contra `CAT_MENSAJE_ORIGENES_MENSAJES`, mismo filtro por
  `COD_ORIGEN_MENSAJE`).
- En `crearListadoTiposReclamos` (`eventos/1002011566-FORM_SCRIPTS.js`), reemplazar la concatenación
  directa de `resultados[i].OBSERVACIONES` por una variable local con resguardo contra `null`/
  `undefined` (mismo patrón ya usado en `crearListadoCategoriasReclamos` y
  `crearListadoSubCategoriasReclamos`), de forma que se muestre el texto si existe y quede vacío en
  limpio si no.
- No se carga ningún dato nuevo en `TIPOS_CATEGORIAS_MENSAJES` — hoy los 3 tipos existentes (Gestión
  Ticket, Mis Pagos, Mis Facturas) tienen `OBSERVACIONES` en `null`; este change solo hace que, el día
  que alguien cargue ese campo, efectivamente se refleje.

## Capabilities

### New Capabilities
- `ingreso_reclamo/observaciones-tipo-reclamo`: la tarjeta de "tipo" del asistente de reclamos muestra
  el texto de `OBSERVACIONES` de `TIPOS_CATEGORIAS_MENSAJES` cuando está cargado, y no muestra nada
  (nunca el string `"undefined"`) cuando no lo está.

### Modified Capabilities
(ninguna — las capabilities existentes de `ingreso_reclamo` no cubren el nivel de "tipo", así que este
comportamiento es una capability nueva, no una modificación de una ya archivada.)

## Impact

- **Código/formulario afectado**: `JK3-ADA/Forms/1002011566-ingreso_reclamo/eventos/1002011566-FORM_SCRIPTS.js`,
  función `crearListadoTiposReclamos` (edición directa de evento ya existente — ver
  `AGENTS.md` del formulario).
- **Tools MCP**: ninguna — no hay cambio estructural de controles, solo edición de JS de un evento
  existente y `compilar_y_previsualizar` al final.
- **Cambios de BD**: sí — `ALTER PROCEDURE PROC_GET_TIPO_CAT_MENSAJE_X_COD` (agrega `T.OBSERVACIONES`
  al `SELECT`/`GROUP BY`/salida). Es DDL: el script se escribe en
  `db-scripts/ingreso_reclamo/pendientes/` y espera confirmación explícita del desarrollador antes de
  ejecutarse (ver `db-scripts/README.md`).
- **Dependencias nuevas**: ninguna — el webservice `getTipoCategoriaFormReclamos` ya está linkeado al
  formulario (`dependencias/dependencias.json`), no cambia su firma de parámetros de entrada, solo
  gana una columna de salida.
- **Otros consumidores de `PROC_GET_TIPO_CAT_MENSAJE_X_COD`** (relevados con `JKMT_DONDE_SE_USA`,
  búsqueda de texto sobre el código guardado — evidencia fuerte, no verdad absoluta): el SP no es
  exclusivo de `ingreso_reclamo`. Todos con **riesgo BAJO**, porque este change solo agrega una
  columna de salida (no quita ni renombra ninguna existente, no toca la firma de entrada):
  - `abm/sac` (riesgo BAJO): usa el webservice `Get_Categoria_Mensj_Defecto`, que llama a este SP.
  - `abm/sac`, controles `ddlTipoAct` y `ddlTipoIni` (riesgo BAJO): usan el webservice
    `gtDatosTipoCatMensaje`, que también llama a este SP.
  - `abm/cat_mensaje`, control `CONTROL_FORM_5737` (riesgo BAJO): mismo webservice
    `gtDatosTipoCatMensaje`.
  - `abm/ingreso_reclamo`, evento `FORM_SCRIPTS` (`mostrarOpcionesTipoCatMensaje`) (riesgo BAJO): ya
    contemplado en el alcance de este change — mismo webservice `gtDatosTipoCatMensaje`.

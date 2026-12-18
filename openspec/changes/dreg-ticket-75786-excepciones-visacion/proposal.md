**Ticket JKmate:** #75786 -- Registro de excepciones de visación por orden incompleta

# Proposal

## Why

En PROMED algunas visaciones se autorizan aunque la orden esté incompleta (falta diagnóstico, fecha,
sello u otro requisito de procesamiento) y hoy esa decisión no queda registrada en ningún lado. Se
necesita dejar constancia de cada excepción y que el visador vea cuántas ya recibió el beneficiario
antes de otorgar otra.

## What Changes

- **Check de excepción** `chkExcepcionOrdenIncompleta` ("Excepción por orden incompleta") en la
  *Ficha de Visaciones*, debajo de `txtObsInterna`. Marca la visación completa (no por artículo) y lo
  puede tildar cualquier usuario que vise. Si está tildado, `txtObsInterna` pasa a ser obligatoria: el
  motivo se escribe ahí, sin campo aparte. La regla se valida en el JS y también en el SP de inserción.
- **Persistencia**: columna nueva `VISACIONES.ES_EXCEPCION SMALLINT DEFAULT 0`; el SP
  `PROC_INSERTAR_VISACIONES_JK3` recibe un parámetro nuevo
  `ES_EXCEPCION` (al final, con `DEFAULT 0`) y lo guardan.
- **Sección Excepciones** (solo informativa, en una línea, debajo de las observaciones y sin empujar
  hacia abajo "Datos de Artículo"): para el beneficiario que se está visando muestra la cantidad de
  excepciones y la fecha de la última. Se cuenta por `VISACIONES.COD_CLIENTE` y sin visaciones
  anuladas (`COMPROBANTES.ANULADO <> 1`). Sin excepciones: cantidad 0 y fecha vacía.
- **Botón "Ver detalle"**: abre el detalle de las excepciones del beneficiario con código de
  visación, fecha, prestador, artículo y observación interna.
- **Dos SP nuevos de consulta**, cada uno expuesto como webservice del mismo nombre:
  `PROC_GET_CANT_EXCEPC_VISACION` (cantidad y última fecha) y `PROC_LIST_EXCEPCIONES_VISACION` (detalle).

Fuera de alcance: control de permisos por usuario, campo aparte para el motivo, reportes de
excepciones y cambios en el portal de prestadores.

## Capabilities

### New Capabilities
- `FichaVisaciones/excepcion-visacion-orden-incompleta`: registro de la excepción al visar, regla de
  observación interna obligatoria, resumen (cantidad y última fecha) y detalle de excepciones por
  beneficiario.

### Modified Capabilities
<!-- Ninguna: no existe spec previa de la Ficha de Visaciones. -->

## Impact

- **Formulario**: `JK3-ADA/Forms/1120810233-FichaVisaciones/` (contenedor `112081175`): control nuevo
  `chkExcepcionOrdenIncompleta`, sección Excepciones (info + botón + detalle), cambios en
  `eventos/1120810233-FORM_SCRIPTS.js` (armado de `parametroVisa` en los dos caminos de guardado,
  reseteo del formulario y consulta del resumen al cargar el beneficiario).
- **Tools MCP para el cambio estructural**: `crear_control`, `mover_control`/`modificar_control` (orden),
  `crear_evento_control` (botón y check), `crear_webservice_desde_procedure`,
  `agregar_parametro_webservice` / `modificar_webservice` (parámetro `ES_EXCEPCION`),
  `linkear_webservice_formulario`, `compilar_y_previsualizar`.
- **Base de datos**: `ALTER TABLE VISACIONES ADD ES_EXCEPCION`; `CREATE OR ALTER` de
  `PROC_INSERTAR_VISACIONES_JK3`; `CREATE OR ALTER` de los SP nuevos
  `PROC_GET_CANT_EXCEPC_VISACION` y `PROC_LIST_EXCEPCIONES_VISACION`. Los scripts salen de la versión vigente de la base **promed-test**
  (DESARROLLO está desfasado: no tiene `PROC_INSERTAR_VISACIONES_JK3` ni
  `VISACIONES.COBRA_COSEGURO_PRESTADOR_EXT`) y los aplica el desarrollador a mano en promed-test.
- **Dependencias nuevas** en `dependencias/dependencias.json`: webservices `PROC_GET_CANT_EXCEPC_VISACION`,
  `PROC_LIST_EXCEPCIONES_VISACION` y los webservices de inserción que el formulario ya usa por fuera del índice
  (`PROC_INSERTAR_VISACIONES_JK3`), a confirmar con el desarrollador antes
  de linkear.
- **Consumidores de los SP modificados** (`JKMT_DONDE_SE_USA` en DESARROLLO). Agregar un parámetro de
  entrada es riesgo **ALTO** según la tabla del repo; se mitiga con el parámetro al final, `DEFAULT 0`
  y `COALESCE(:ES_EXCEPCION, 0)`, de modo que quien no lo envía siga funcionando igual:
  - `PROC_INSERTAR_VISACIONES_JK3`: `abm/FichaVisaciones` (ALTO), `abm/FichaDePresupuestoDeCoberturaInt`
    (ALTO), `abm/FichaDePresupuestoDeCoberturaExt` (ALTO).

## Pendiente

- Confirmar con Blas Garay (PROMED) si `VISACIONES.COD_CLIENTE` es el titular o el beneficiario: de eso
  depende que "excepciones del beneficiario" cuente al titular o a la persona puntual.

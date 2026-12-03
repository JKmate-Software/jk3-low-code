# Design

## Context

- `abm/linksCuponesPagoZunda` (1125813949) no es ABM (`NOMBRE_TABLA` vacío). Hoy tiene `selCliente`,
  `selCodConfig` (INPUT INT), `btnBuscar` (click -> `PROC_GET_CUPONES_PEND_FACTU`) y la SELGRID
  `GRID_CUPONES`, todos en la raíz (ORDEN 1-4). `FORM_SCRIPTS` y `FORM_ONLOAD` están vacíos (`//`).
- El link es `https://pzunda.jakemate.net/abm/cuponPagoZunda?codigo=` || `TRIM(CODIGO_VALIDACION)`. La
  página del cupón resuelve el código con `PROC_GET_CONF_CUO_PER_X_COD_VAL`.
- En la base de Zunda (`firebird-zunda`), 860 de 862 configuraciones tienen código: todos de 36
  caracteres, todos distintos, con formato `UUID_TO_CHAR(GEN_UUID())`. La columna es `VARCHAR(36)` en
  DESARROLLO.

## Goals / Non-Goals

**Goals:** generación por solicitud, con el mismo formato de código, segura ante dos usuarios generando a
la vez, y con toda la lógica en la base.

**Non-Goals:** ver "Fuera de alcance" en proposal.md. Tampoco se agrega auditoría de quién generó el
código: la tabla no tiene columna para eso y no se pidió.

## Decisions

1. **UUID con `UUID_TO_CHAR(GEN_UUID())`.** Mantiene el formato de los 860 códigos existentes (36
   caracteres, 122 bits aleatorios) y no es adivinable. No se usa un hash de 16 caracteres: cambiaría el
   formato sin beneficio y la única UDF parecida en Zunda es `SRAND`. La unicidad no se fuerza con
   constraint: la probabilidad de colisión de un UUID v4 es despreciable, y agregar un índice único sobre
   la columna es un cambio de esquema fuera de alcance.
2. **`UPDATE` condicionado + `ROW_COUNT`.** `PROC_GEN_COD_VALID_CUPON_ZUNDA` valida con `IF` (parámetro
   nulo, configuración inexistente, código ya cargado) y hace
   `UPDATE ... WHERE COD_CONFIGURACION = :P AND (CODIGO_VALIDACION IS NULL OR TRIM(CODIGO_VALIDACION) = '')`.
   Si `ROW_COUNT` = 0, devuelve `RESULTADO` = 0. Así cubre la carrera entre dos usuarios sin bloqueos
   explícitos. No usa `WHEN ... DO` (firebird-conventions): las excepciones de la base se propagan.
   Prefijo `PROC_GEN_`, como `PROC_GEN_MOV_TRASL_ANT_CLI_JK3` (30 caracteres, dentro de 31).
   Alternativa descartada: un SP público con un `PRV_` que haga el trabajo. Un solo `UPDATE` no lo justifica.
3. **Buscador INPUT SEARCH por número, no SELECT AJAX.** Lo decidió el desarrollador. En DESARROLLO hay
   611.051 configuraciones sin código, y en Zunda muchas afiliaciones no llevan cupón: un SELECT AJAX que
   las liste todas no escala. Acotarlo por fecha de carga sería un criterio inventado.
   `PROC_GET_CONF_COD_VALID_ZUNDA(P_COD_CONFIGURACION)` (29 caracteres) devuelve `COD_CONFIGURACION`,
   `TITULAR` (`CLIENTES.NOMBRE` por `C.COD_CLIENTE`, `LEFT JOIN`), `TIENE_CODIGO` (0/1), `RESULTADO` y
   `MENSAJE_ERROR` (`RESULTADO` = 0 si falta el parámetro o la solicitud no existe). Que la solicitud ya
   tenga código no es un error: la búsqueda lo informa con `TIENE_CODIGO`. `txtBuscarSolicitud` es INPUT
   SEARCH (34): trae lupa (ClickBuscar, 3000) y goma (ClickLimpiar, 3005) integradas, sin botón Buscar
   aparte. Enter no dispara ClickBuscar de forma nativa, así que el keyup (14) lo llama ante Enter. El JS
   valida que el valor sea numérico. No se reusa `selCodConfig`, que filtra el listado existente.
   (La primera versión usaba INPUT INT + botón Buscar; el desarrollador pidió INPUT SEARCH al revisarla.)
4. **El botón genera sobre la solicitud buscada, no sobre lo escrito.** `FORM_SCRIPTS` guarda en
   `codSolicitudBuscada` el `COD_CONFIGURACION` devuelto por la búsqueda, y `btnGenerarCodigo` envía ese
   valor. Cualquier tecla distinta de Enter en `txtBuscarSolicitud`, y la goma, lo borran, ocultan el
   botón y vacían los STATIC. Así no se genera para un número distinto del que el usuario vio con su
   titular. `FORM_ONLOAD` oculta el botón al abrir; solo se muestra cuando la búsqueda encuentra una
   solicitud sin código.
5. **Sin link al generar.** Solo se avisa; el link sale de `GRID_CUPONES` (emitidas no facturadas). Lo
   decidió el desarrollador: sin cuota emitida, la página del cupón queda en blanco. Tras el éxito, el
   panel se vacía (número, STATIC y botón oculto) para la próxima solicitud, a pedido del desarrollador:
   que el resultado quede a la vista confundía. Si el SP rechaza (otro usuario generó antes), se repite
   la búsqueda para mostrar el estado "Generado".
6. **Resultado en STATIC (6).** `lblTitularSolicitud` ("Titular") y `lblEstadoCodigo` ("Código de cupón")
   se cargan con `.val()` (el STATIC se renderiza como input de solo lectura con su etiqueta). El
   desarrollador pidió campos rotulados en vez de texto suelto; reemplazan al HTMLBOX de la primera
   versión. Estado: "Sin generar" o "Generado (el link está en el listado)".
7. **Layout.** Un PANEL (11) `pnlGenerarCodigo` ("Generar código de cupón", `col-md-12`) con ORDEN 1 en
   la raíz, separado del listado. Adentro, en una fila: `txtBuscarSolicitud` (`col-md-3`),
   `lblTitularSolicitud` (`col-md-4`), `lblEstadoCodigo` (`col-md-3`) y `btnGenerarCodigo` (`col-md-2`),
   ORDEN 1-4. Los controles existentes pasan a ORDEN 2-5. Anchos solo por `RESPONSIVE`.
8. **JS.** Funciones `buscarSolicitudCupon()`, `generarCodigoCupon()`, `limpiarResultadoSolicitud()` y
   `mostrarResultadoSolicitud(fila)` en `FORM_SCRIPTS` (se conserva `copiarAlPortapapeles`, que usa la
   grilla). Los eventos ClickBuscar, ClickLimpiar y keyup de `txtBuscarSolicitud` y click (2) de
   `btnGenerarCodigo` solo las llaman (tipos permitidos según `relaciones_controles` para 34 y 25). Se
   avisa con `BSAlert` en los tres caminos de fallo (jk3-javascript-conventions), y cada llamada arma su
   propio objeto de parámetros (EVT-02). Los eventos de los controles de la primera versión, ya
   eliminados, quedan huérfanos en la base: no hay tool para borrar eventos.

## Risks / Trade-offs

- [Un usuario genera un código a una solicitud que no lleva cupón] -> No hay daño: el link solo aparece
  en el listado si hay cuota emitida, y la decisión de qué solicitudes llevan cupón es del cliente. No hay
  forma de borrarlo desde el formulario (fuera de alcance). Si hiciera falta, se borra a pedido.
- [DESARROLLO (PLENITEST) no tiene los datos de Zunda] -> La prueba se hace con una configuración de
  DESARROLLO sin código (hay más de 600 mil) y otra con código. Generar el código en esa configuración de
  prueba cambia un dato de DESARROLLO: se elige una configuración de baja o de prueba y se deja anotada en
  tasks.md. Volverla a NULL es un `UPDATE` que solo se corre con ok del desarrollador.
- [Diferencias de esquema entre DESARROLLO y Zunda] -> Verificado: `CODIGO_VALIDACION` existe en
  DESARROLLO. Los SP son nuevos y no reemplazan nada.

## Migration Plan

1. Aplicar `db-scripts/linksCuponesPagoZunda/pendientes/generar-codigo-cupon.sql` en DESARROLLO (con
   jkmate-apply).
2. Webservice, controles y evento. Compilar y probar.
3. Pase a Zunda: los dos SP, los dos webservices y el formulario, en paquete y fuera de este change. Rollback:
   `DROP PROCEDURE` de los dos SP (en el encabezado del script) y eliminar los controles nuevos.

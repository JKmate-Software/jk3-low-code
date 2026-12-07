# Design

## Context

- El perfil de imputación configura **categorías** de gasto (`DET_PERFIL_CAT_GASTOS`: `COD_PERFIL_IMP_FACT`,
  `COD_CAT_GASTO`, `POR_DEFECTO`); cada categoría (`CAT_GASTOS`) puede tener varios gastos (`GASTOS.COD_CAT_GASTO`).
- `abm/imputyfacturacion` (1111111704): `CargarGastos()` (`eventos/1111111704-FORM_SCRIPTS.js:247`) llena
  `SelectCatClientePun` (SELECT 15) con `PROC_GET_CAT_GAST_X_PERF` (`COD_CAT_GASTO`/`CATEGORIA`), preselecciona la
  `POR_DEFECTO` o la única, y la oculta con interés prorrateado. Se llama desde la carga del formulario
  (`FORM_SCRIPTS.js:165`) y desde `SELECTPERFILES_ONSELECTITEM`. Las líneas 249-250 conservan comentada una versión
  anterior que listaba gastos (`getGastos`, `COD_GASTO`/`DESCRIPCION`).
- El valor del combo se manda como `COD_GASTO` en la validación (`FORM_SCRIPTS.js:2498-2505` exige el combo con
  punitorio, `:2533` lo asigna, `:2590` lo envía a `PROC_VALIDAR_PROCESAR_PAGOS_YF`) y en el proceso (`:2703` y `:2749`,
  `setProcesarPagosYF`).
- `PROC_PROCESAR_PAGOS_YF` toma `COD_GASTO` del perfil solo si llega NULL (`MAX(G.COD_GASTO)` de las categorías del
  perfil) y valida solo `COD_GASTO IS NULL` (#7099). Todo consumidor (`DET_COMP`, `GENND`, `GENNDCOM`,
  `PROC_INSERT_DETCOMP_GASTO`) lo usa como `GASTOS.COD_GASTO`.
- La versión de `PROC_PROCESAR_PAGOS_YF` en DESARROLLO es la de
  `db-scripts/imputyfacturacion/aplicados/20261203-fl-7099-proc_procesar_pagos_yf-validacion.sql` (cuerpo de 47730
  caracteres, igual a `RDB$PROCEDURE_SOURCE` al 2026-12-04).

## Goals / Non-Goals

**Goals:**
- Que `COD_GASTO` sea siempre un gasto real elegido por el cajero, sin depender de que categoría y gasto compartan código.
- Que un `COD_GASTO` inválido nunca llegue a un error de base: lo frena el formulario y, si igual llega, `YF`.

**Non-Goals:**
- Convertir `SelectCatClientePun`/`SelectCatDescuento` a SELECT AJAX (CTRL-01): queda para otro change.
- Cambiar `PROC_VALIDAR_PROCESAR_PAGOS_YF`, `GENND`, `GENNDCOM` o `DET_COMP`.
- Resolver en la BD qué gasto corresponde a una categoría (regla que hoy no existe).

## Decisions

### 1. Dos combos en cascada: categoría -> gasto
Se mantiene `SelectCatClientePun` con las categorías del perfil (es lo que configura el usuario en el perfil) y se suma
`SelectGastoPun` con los gastos de la categoría elegida. Si hay un solo gasto se selecciona solo. Decidido con el
desarrollador el 2026-12-04.
- Alternativa descartada: un único combo de gastos de las categorías del perfil. Más simple, pero el cajero deja de ver
  la categoría, que es lo que se configura en el perfil.
- Alternativa descartada: seguir mandando la categoría y que la BD elija el gasto. Cambia la firma de `YF`/`GENND` y
  exige una regla (qué gasto si hay varios) que no está definida en ningún lado; el `MAX(G.COD_GASTO)` del perfil es un
  fallback, no una regla de negocio.
- Alternativa descartada: que `YF` interprete el número como gasto o categoría según exista. Si existen un gasto y una
  categoría distintos con el mismo código, es ambiguo.

### 2. `SelectGastoPun` como SELECT (15) cargado desde el JS
Igual que su hermano `SelectCatClientePun`: `WebserviceJKMT.Ejecutar("PROC_GET_GASTOS_X_CAT_GASTO", ...)` y
`CargarDdl`. Decidido con el desarrollador el 2026-12-04. Es un desvío consciente de CTRL-01 (SELECT AJAX): mezclar un
17 filtrado por un 15 en la misma cascada, con preselección y autoselección, suma riesgo sin beneficio en este change.
Pasar los dos combos (y `SelectCatDescuento`) a 17 queda como sugerencia para otro change.

### 3. Carga en cascada
- `CargarGastos()` llena las categorías como hoy y al final llama a una función nueva `cargarGastosMoratorio()`.
- `cargarGastosMoratorio()` vacía `SelectGastoPun`; si hay categoría elegida llama a `PROC_GET_GASTOS_X_CAT_GASTO`
  (`P_COD_CAT_GASTO`), carga el combo y, si hay un solo gasto, lo selecciona. El `callbackError` avisa con `BSAlert`.
- Evento `change` (tipo 17, permitido para COD_TIPO_CONTROL 15) en `SelectCatClientePun` que llama a
  `cargarGastosMoratorio()`.
- Con `usaInteresProrrateado == 1` se oculta también `SelectGastoPun` en `CargarGastos()` y en `FORM_ONLOAD` (mismo
  motivo que el combo de categorías: la plataforma lo vuelve a mostrar después del `FORM_ONLOAD`).
- La carga es asincrónica; la validación del cobro (Decisión 4) cubre el caso de cobrar antes de que termine.

### 4. Validación en el formulario y armado de `COD_GASTO`
Con punitorio > 0 y sin interés prorrateado, en la validación previa (`FORM_SCRIPTS.js:2498`): sin categoría ->
"Favor seleccionar la Cat. Cliente Moratorio"; categoría sin gastos (combo de gastos sin opciones) -> "La categoría
<CATEGORIA> no tiene gastos de moratorio cargados"; gasto sin elegir -> "Favor seleccionar el gasto de moratorio". En
`:2533` y `:2703` `COD_GASTO` pasa a tomar `$("#SelectGastoPun").val()`.

### 5. `PROC_GET_GASTOS_X_CAT_GASTO`
SP nuevo de lectura (27 caracteres): `P_COD_CAT_GASTO INTEGER` -> `COD_GASTO INTEGER`, `DESCRIPCION VARCHAR(50)`,
ordenado por `DESCRIPCION`. Sin contrato `RESULTADO`/`MENSAJE_ERROR`, como su par `PROC_GET_CAT_GAST_X_PERF`: es un
listado para un combo, sin validaciones propias; lista vacía es un caso válido (categoría sin gastos) que el formulario
informa. Webservice con el mismo nombre, alta con `crear_webservice_desde_procedure` (linkea al formulario).

### 6. Validación de existencia en `PROC_PROCESAR_PAGOS_YF`
Bloque nuevo después de la validación de la #7099 y antes de `PROC_GRABAR_MOV_FONDOS_JK3` (antes de cualquier
escritura): si `COD_GASTO` no es NULL, hay alguna cuota seleccionada con `PUNITORIO > 0` y `COD_GASTO` no existe en
`GASTOS` -> `RESULTADO = 0`, `ERROR` con el código recibido, `SUSPEND`, `EXIT`. Mismo patrón que las validaciones
existentes del SP (contrato `RESULTADO`/`ERROR` propio de `YF`).
- Condicionado a punitorio para no rechazar cobros sin punitorio que hoy funcionan con un formulario sin actualizar
  (que siempre manda la categoría preseleccionada).
- Alcanza también a la rama de nota de débito: ahí un `COD_GASTO` inexistente hoy termina en error de FK; se cambia un
  error de base por un mensaje claro. No cambia ningún cobro que hoy se grabe bien.

## Risks / Trade-offs

- [Formulario actualizado sin el SP, o al revés] -> El formulario solo cambia qué valor manda; el SP solo agrega un
  rechazo. Cualquiera de los dos sin el otro no rompe lo que hoy funciona. Se despliegan juntos igual.
- [Clientes con categoría y gasto de distinto código que hoy facturan el gasto equivocado sin error] -> Con el change
  pasan a facturar el gasto elegido. Es la corrección buscada; se avisa en la tarea.
- [Martínez: gasto y categoría con el mismo código como contingencia] -> Sigue funcionando: el combo de gastos lista ese
  gasto y lo autoselecciona.
- [Perfiles con categorías sin gastos] -> El cobro con punitorio se frena en el formulario con un mensaje claro. La
  verificación previa del despliegue lo detecta.

## Migration Plan

1. DESARROLLO: rollback de `YF`, scripts de `pendientes/`, webservice, controles, eventos, compilar, probar.
2. Martínez: paquete con los dos SP (`PROC_GET_GASTOS_X_CAT_GASTO` antes que `YF`) y el formulario, más una
   verificación previa que liste por perfil cada categoría y su cantidad de gastos (debe ser al menos 1). Rollback: el
   respaldo de `YF` del cliente y `DROP PROCEDURE PROC_GET_GASTOS_X_CAT_GASTO`.

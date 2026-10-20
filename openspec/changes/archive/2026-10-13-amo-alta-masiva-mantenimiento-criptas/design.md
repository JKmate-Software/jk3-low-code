## Context

El formulario `abm/mantenimiento_criptas` (111741704) existe pero está vacío (plantilla JK3 1, sin
controles, sin eventos, sin dependencias). Ver `proposal.md` - Why.

Estado actual del modelo, relevado en DESARROLLO:

- **Cripta construida:** `COSTOS_PARCELAS` con `OBRA_FINALIZADA = 1`. Hay un registro finalizado por
  parcela y su `FECHA_DESDE` es la fecha de construcción.
- **Cripta → contrato → titular:** es el mismo camino que usa el browser del alta individual
  (`PROC_GET_CONTRATO_X_PROPUESTA`): `CONTRATOS_PARCELAS.COD_PARCELA` →
  `CONTRATOS.COD_CONTRATO = CONTRATOS_PARCELAS.COD_CONTRATO_PARCELA` → `CONTRATOS.COD_PROPUESTA` →
  `PROPUESTA`. El titular sale de `CONTRATOS_CLIENTES` + `CARACTER_TITULARES`
  (`TIPO_CARACTER = 'Titular'`, con fallback al primer cliente del contrato). `PROPUESTA` no tiene
  columna de cliente.
- **Estado del contrato:** `CONTRATOS.COD_ESTADO_CONTRATO` → `ESTADOS_CONTRATOS`, con la bandera
  `ACTIVO`. En DESARROLLO: NORMAL (2, `ACTIVO = 1`), BAJA (3, `ACTIVO = 0`) y UTILIZADO (4,
  `ACTIVO = 0`). Corrección del desarrollador (2026-10-01): se usa el contrato de venta y su
  `ACTIVO = 1`, no `PROPUESTA.COD_ESTADO_PROPUESTA`.
- **Precontratos:** no se usan (corrección del desarrollador, 2026-10-01).
  `PRE_CONTRATOS_ARTICULOS.FECHA_INICIO_MANTENCION` es el único campo de inicio de mantenimiento de
  la base, pero es del precontrato: no se graba.
- **Alta individual (`PROC_INSERT_CONFIG_MANT`):** copia la plantilla a `CONFIG_CUOTAS_PERIODICAS`,
  crea el medio de cobro si viene vacío, calcula el importe con `CAT_CUOTAS_SERVICIOS`, genera la
  cuota 1 por el importe completo y registra `CUOTAS_PERIODICAS_SERVICIOS`,
  `CONFIG_CUOTAS_PER_FECHAIMPORTE` y `MENSAJES_CLIENTES`. Tiene lógica de `DIA_CORTE`,
  `MESES_BONFICADOS` y `PRJ_HONDURAS`. La versión vigente la maneja el change `flujo-completo`
  (APELAEZ).
- **Precio del artículo de mantenimiento:** los artículos son los `CAT_CUOTAS_SERVICIOS.COD_SERVICIO`
  de la categoría (por ejemplo `MANTPF`, `MANTMG`), y su precio está en
  `DET_LISTAS_PRECIOS_ARTICULOS.PRECIO_VENTA` de la lista `PLANTILLAS_CUOTAS_PERIODICAS.COD_LISTA_PRECIO_ARTICULO`.
- **Proceso anual (`GENERAR_CUOTAS_PER_GRAL` → `GENERAR_CUOTAS_PERIODICAS`), relevado en la tarea 1.2:**
  - no lee `COD_MEDIO_COBRO`;
  - numera la próxima cuota como `MAX(CUOTA) + 1` y la hace arrancar en `FECHA_HASTA + 1` de la última
    cuota no anulada (sin cuotas, en `FECHA_INICIO`);
  - con `USAR_PRECIOS_CATEGORIA = 1`, cobra `SUM(CAT_CUOTAS_SERVICIOS.IMPORTE)` vigente a la fecha de
    la cuota. Con 0, cobra el `CONFIG_CUOTAS_PER_FECHAIMPORTE` vigente, y si no hay usa
    `CONFIG_CUOTAS_PERIODICAS.IMPORTE`. Nunca lee la lista de precios.
  - Las 12 plantillas de `PROC_GET_PLANTILLAS_CAT_CUO_MAN(NULL)` tienen `USAR_PRECIOS_CATEGORIA = 1`,
    y 4 de ellas no son anuales (576 y 577 son mensuales; 445 y 446, semestrales).
- **Datos de prueba:** DESARROLLO no tiene casos útiles. De 581 parcelas finalizadas, 1 tiene
  contrato y ninguna tiene precontrato. La instancia destino es **Tepic**.

## Goals / Non-Goals

**Goals:**
- Que el cálculo de las candidatas y del precio anual viva en SQL, en una sola regla que usen la
  búsqueda y el alta.
- Que cada línea se procese de forma aislada: si una falla, se excluye con motivo y no deshace las
  demás.
- Que el alta individual y su SP queden intactos.

**Non-Goals:**
- Modificar `PROC_INSERT_CONFIG_MANT`, `abm/alta_cuotas_periodicas_mant` o el proceso anual de
  generación de cuotas. Si el proceso anual no tolera el medio de cobro vacío, se informa y se
  resuelve en otro change (ver Riesgos).
- Tocar el nombre, la categoría o los módulos del proceso 111741704.
- Replicar `DIA_CORTE`, `MESES_BONFICADOS` o `PRJ_HONDURAS` del alta individual (ver Decisión 5).

## Decisions

**1. Dos SP nuevos y públicos, sin tocar el alta individual.**
- `PROC_LIST_CRIPTAS_INI_MANT` (26 caracteres): consulta de candidatas.
- `PROC_INS_MANT_CRIPTAS_MASIVO` (28 caracteres): alta masiva.

Los dos se invocan directo desde un webservice, así que siguen el contrato
`RESULTADO`/`MENSAJE_ERROR` de `firebird-conventions`, con parámetros `P_`. El webservice se llama
igual que el SP (`jk3-javascript-conventions`) y se crea con `crear_webservice_desde_procedure`.

La regla de "cripta candidata" y el cálculo del precio anual van en un SP privado
`PRV_GET_CRIPTA_INI_MANT` (23 caracteres), que llaman los dos SP públicos. Así la búsqueda y la
revalidación del alta no pueden divergir.

Alternativa descartada: extender `PROC_INSERT_CONFIG_MANT`. Habría que agregarle parámetros (riesgo
ALTO para su único consumidor), desactivar la creación automática del medio de cobro y el cálculo por
servicios, y coordinar con el change `flujo-completo` que es dueño de su versión.

**2. Firma de `PROC_LIST_CRIPTAS_INI_MANT`.**
- Entradas: `P_COD_PLANTILLA`, `P_FECHA_INICIO` (`DATE`), `P_INICIAR_ANIO_SIGUIENTE` (`SMALLINT`),
  `P_COD_MANZANA`, `P_UBIC_LETRA_DESDE`, `P_UBIC_NRO_DESDE`, `P_UBIC_LETRA_HASTA`,
  `P_UBIC_NRO_HASTA`, `P_FECHA_CONS_DESDE`, `P_FECHA_CONS_HASTA`. Todos los filtros son opcionales.
- Salida por fila: `COD_PARCELA`, `COD_PROPUESTA`, `CONTRATO` (legajo), `COD_CLIENTE`, `CLIENTE`,
  `UBICACION`, `MANZANA` (`MANZANA.NOMBRE`), `PARCELA` (`PARCELA.LEGAJO`), `FECHA_CONSTRUCCION`,
  `PRECIO_ANUAL`, `PRIMER_CARGO`, `RESULTADO`, `MENSAJE_ERROR`. `MANZANA` y `PARCELA` se agregaron el
  2026-10-01, a pedido del desarrollador, para mostrarlas en la grilla al lado de la ubicación.
- Si la plantilla no existe, no es anual (Decisión 10) o su lista de precios no está vigente a la
  fecha, devuelve una sola fila con `RESULTADO = 0`.
- El rango de ubicación se compara primero por letra y después por número:
  `(L > Ld OR (L = Ld AND N >= Nd)) AND (L < Lh OR (L = Lh AND N <= Nh))`.

**3. Alta masiva con las líneas en un BLOB CSV.**
`PROC_INS_MANT_CRIPTAS_MASIVO` recibe:
- los datos de la cabecera como parámetros escalares: `P_COD_PLANTILLA`, `P_FECHA_INICIO`,
  `P_INICIAR_ANIO_SIGUIENTE`, `P_COD_USUARIO`;
- las líneas en `P_LINEAS BLOB SUB_TYPE 1`, una por renglón, con el formato
  `COD_PARCELA;COD_PROPUESTA;PRIMER_CARGO` y el importe con punto decimal.

Devuelve una fila por línea: `COD_PARCELA`, `COD_PROPUESTA`, `UBICACION`, `COD_CONFIGURACION`,
`PROCESADA` (0/1), `RESULTADO`, `MENSAJE_ERROR` (el motivo). Si falla la cabecera (plantilla
inexistente o no anual, usuario o fecha), devuelve una sola fila con `RESULTADO = 0` y no procesa
ninguna línea.

Se usa CSV y no JSON porque Firebird 3 no tiene funciones para parsear JSON. Los importes viajan
dentro del BLOB, así que no hace falta declarar un parámetro de monto. Eso esquiva el `TODO` sin
resolver del mapeo `DECIMAL` → webservice.

**4. Cada línea en su propio bloque con `WHEN ANY`.**
Cada línea se procesa dentro de un `BEGIN ... WHEN ANY DO ... END`. En Firebird, un error dentro del
bloque deshace solo lo que escribió ese bloque (savepoint implícito).

Antes de escribir, cada línea pasa por validaciones explícitas, cada una con su motivo:
- la cripta no es candidata o ya tiene el mantenimiento iniciado;
- la cripta no tiene un contrato activo (`ESTADOS_CONTRATOS.ACTIVO = 1`), o el contrato no tiene
  propuesta (la configuración de cuota se vincula por `COD_PROPUESTA`);
- algún artículo de mantenimiento no tiene precio en la lista de precios de la plantilla;
- el primer cargo es menor o igual a 0 sin "Iniciar el año siguiente".

Sin precontratos desaparecen las exclusiones "sin precontrato" y la del trigger
`TR_PRE_CONTRATOS_ARTICULOS_BI` (2026-10-01): el SP ya no escribe `PRE_CONTRATOS_ARTICULOS`.

`WHEN ANY` es solo un respaldo para errores no previstos. Como Firebird 3 no expone el texto del
error, en ese caso el motivo es genérico e incluye `GDSCODE`.

**5. Qué escribe cada línea procesada.**
Sea `F` la fecha de inicio normalizada al día 1 y `A` = 01/01 del año siguiente al de `F`.
- `CONFIG_CUOTAS_PERIODICAS`: los campos de la plantilla y la categoría, igual que el alta
  individual (talonarios, moneda, lista de precios, periodicidad, interés, vencimiento, estado de
  deuda y el `FECHA_BAJA` que se deriva de él). Además:
  - `USAR_PRECIOS_CATEGORIA` = 0, sin copiarlo de la plantilla (las 12 de mantenimiento tienen 1).
    Con 0, el proceso anual cobra el precio de lista de `CONFIG_CUOTAS_PER_FECHAIMPORTE`; con 1
    cobraría `SUM(CAT_CUOTAS_SERVICIOS.IMPORTE)`. Así la fuente del precio es la lista de precios
    del artículo tanto en el primer cargo como en las cuotas siguientes. Decisión del desarrollador
    (2026-09-30), después de evaluar copiarlo de la plantilla;
  - `COD_CLIENTE` = titular del contrato;
  - `COD_PROPUESTA` = la de la cripta;
  - `FECHA_INICIO` = `A` y `PRIMER_CUOTA` = `A`;
  - `COD_MEDIO_COBRO` = `NULL`;
  - `IMPORTE` = precio anual de lista;
  - `DESCRIPCION` = `'Mantenimiento PARC: ' || PARCELA.LEGAJO` (truncada a 50), el mismo concepto
    por defecto que arma el alta individual;
  - `COD_USUARIO` = `P_COD_USUARIO`.
- `CUOTAS_PERIODICAS_SERVICIOS`: una fila por artículo de mantenimiento, con su precio de lista.
- `CONFIG_CUOTAS_PER_FECHAIMPORTE`: `(COD_CONFIGURACION, A, precio anual)`.
- `CUOTAS_PERIODICAS`: solo si el primer cargo es mayor a 0. Cuota 1, pago 1,
  `FECHA_CUOTA` = `F`, `FECHA_HASTA` = 31/12 del año de `F`, `FECHA_VENCIMIENTO` = `FECHA_HASTA`,
  `MONTO` = primer cargo, `PUNITORIO`/`GASTOS`/`DESCUENTO`/`ANULADO` en 0 (por el `DEFAULT` de sus
  dominios, con el mismo `INSERT` que el alta individual) y sin talonario ni comprobante.

Modelo (decisión del desarrollador, 2026-09-30): las escrituras copian las de
`PROC_INSERT_CONFIG_MANT` (mismas tablas, columnas, generador y aviso), pero el SP masivo no lo
invoca. Solo cambian las reglas de fecha y precio de esta decisión. Llamarlo por cada línea
obligaría a deshacer después el medio de cobro que crea, el precio de categoría, la cuota de un mes
completo y el corrimiento por `DIA_CORTE`.
- `MENSAJES_CLIENTES`: un aviso con el mismo formato que el alta individual, con el texto
  `'Alta masiva de mantenimiento de cripta (configuracion N)'`. No se usa la columna
  `COD_CONFIGURACION`: existe en DESARROLLO pero no en Tepic (relevado el 2026-09-30 al aplicar allá),
  así que el código de la configuración viaja en el texto.

No se replican `DIA_CORTE`, `MESES_BONFICADOS` ni `PRJ_HONDURAS`. La tarea fija la regla de inicio
(configuración el 01/01 y proporcional aparte), y esas reglas moverían la fecha. `PRJ_HONDURAS` no
aplica en Tepic.

**6. Regla de "mantenimiento iniciado" (control de duplicados).**
Una cripta tiene el mantenimiento iniciado si la propuesta de su contrato tiene en
`CONFIG_CUOTAS_PERIODICAS` una configuración de la categoría de la plantilla elegida con
`FECHA_BAJA` nula. (Hasta el 2026-10-01 también se miraba `PRE_CONTRATOS_ARTICULOS`; se quitó al
dejar de usar precontratos.)

El alta vuelve a evaluar la regla dentro del mismo bloque de la línea, antes de escribir. Así se
cubren el doble click y dos operadores trabajando a la vez.

**7. Contrato activo por la bandera `ESTADOS_CONTRATOS.ACTIVO`.**
Se filtra `CONTRATOS` por `COD_ESTADO_CONTRATO` con `ESTADOS_CONTRATOS.ACTIVO = 1` (corrección del
desarrollador, 2026-10-01). La bandera no depende de los códigos de cada instancia, así que no hace
falta verificar un código en Tepic.
- Reemplaza a la versión anterior, que filtraba `PROPUESTA.COD_ESTADO_PROPUESTA = 2` (NORMAL).

**8. Formulario: cabecera, filtros y grilla.**
Controles (IDs de la spec):
- Filtros: `FILTRO_MANZANA` (combo sobre `MANZANA`), `FILTRO_UBIC_LETRA_DESDE`,
  `FILTRO_UBIC_NRO_DESDE`, `FILTRO_UBIC_LETRA_HASTA`, `FILTRO_UBIC_NRO_HASTA`,
  `FILTRO_FECHA_CONS_DESDE`, `FILTRO_FECHA_CONS_HASTA` y `BTN_BUSCAR`.
- Cabecera: `PLANTILLA` (combo sobre el mismo origen que el alta individual,
  `PROC_GET_PLANTILLAS_CAT_CUO_MAN(NULL)`, filtrado a plantillas anuales: Decisión 10), `FECHA_INICIO`
  y `CHK_INICIAR_ANIO_SIGUIENTE`.
- `GRILLA_CRIPTAS`, una `SELGRID` (tipo 20) en modo multiselección, con las columnas de la Decisión 2. Solo `PRIMER_CARGO`
  es editable. No es una `DATAGRID`: esa grilla es para ABM y no dibuja el encabezado de la
  columna de selección, por lo que DataTables fallaba al llenarla (corregido el 2026-10-01).
- Botones `BTN_TODAS`, `BTN_NINGUNA` y `BTN_GENERAR`.

Los anchos se fijan con `RESPONSIVE`. El JS sigue `jk3-javascript-conventions` y toma como modelo
los eventos de `abm/alta_cuotas_periodicas_mant` (111741591): funciones con prefijo propio en
`SCRIPT`, `COD_USUARIO: _cod_usuario`, fechas con `moment(...).format("YYYY-MM-DD")` y lectura del
contrato `RESULTADO`/`MENSAJE_ERROR` de la respuesta.
- las funciones van en `SCRIPT` y los eventos solo las llaman;
- la invocación es `WebserviceJKMT.Ejecutar`, con las fechas en `'AAAA-MM-DD'` y los nulos como
  parámetro omitido;
- los mensajes son `BSAlert`, y la grilla se maneja con `FuncionesGrillas.llenarGrilla` /
  `modoMultiseleccion` / `seleccionado`.

Si cambia `PLANTILLA`, `FECHA_INICIO` o `CHK_INICIAR_ANIO_SIGUIENTE`, la grilla se limpia y hay que
volver a buscar. Así el sugerido nunca se calcula en JS, solo en el SP.
- Alternativa descartada: recalcular en JS. Duplica la fórmula y pisa las ediciones sin avisar.

Durante la llamada, `BTN_GENERAR` queda deshabilitado. Al volver, se muestra el resumen (Decisión 3)
y se repite la búsqueda.

**9. Redondeo.** `PRIMER_CARGO = ROUND(PRECIO_ANUAL / 12 * (13 - mes de F), 2)`.

**10. Solo plantillas anuales.**
El proporcional hasta diciembre (Decisión 9) y la configuración al 01/01 solo encajan con cuotas
anuales. Con una plantilla mensual o semestral, el proceso anual emitiría cuotas mensuales o
semestrales desde el 01/01 por el precio anual completo.
- El combo `PLANTILLA` usa el dataset
  `SELECT G.COD_PLANTILLA_CUOTA_PERIODICA, G.NOMBRE FROM PROC_GET_PLANTILLAS_CAT_CUO_MAN(NULL) G
  JOIN PLANTILLAS_CUOTAS_PERIODICAS P ON P.COD_PLANTILLA_CUOTA_PERIODICA = G.COD_PLANTILLA_CUOTA_PERIODICA
  WHERE P.PERIODO_CUOTA = 1 AND P.TIEMPO_PERIODO_CUOTA = 'Año'`.
- `PRV_GET_CRIPTA_INI_MANT` vuelve a validar la periodicidad, así que los dos SP públicos rechazan
  una plantilla no anual con `RESULTADO = 0` aunque llegue por fuera del combo.

## Risks / Trade-offs

- **[El proceso anual podría no tolerar el medio de cobro vacío, o podría calcular la cuota con otra
  fuente de precio (servicios de la categoría o `USAR_PRECIOS_CATEGORIA`) o con otra numeración de
  cuotas (ya existe la cuota 1)]** → Revisado en la tarea 1.2. El medio de cobro y la numeración son
  compatibles. El proceso anual no se modifica.
- **[Precio congelado en la configuración]** → Con `USAR_PRECIOS_CATEGORIA = 0`, las cuotas anuales
  salen de `CONFIG_CUOTAS_PER_FECHAIMPORTE`. Si la lista de precios aumenta, estas configuraciones no
  toman el aumento solas: hay que cargarles una nueva fila de `CONFIG_CUOTAS_PER_FECHAIMPORTE` (fuera
  de este change). Además, se comportan distinto de las del alta individual, que usan el precio de la
  categoría. Lo aceptó el desarrollador (2026-09-30).
- **[Artículos que no están en la lista de precios]** → En DESARROLLO, el servicio `MANT` de las
  categorías 444 y 446 no está en la lista 14. Esas criptas quedan excluidas con el motivo "sin
  precio en la lista de precios". Hay que revisarlo con datos de Tepic.
- **[Mantenimientos cargados por el alta individual en otra categoría no se detectan como
  duplicados]** → La regla solo mira la categoría de la plantilla elegida. Se informa en el resumen de la tarea, y se revisa con datos de
  Tepic si hace falta ampliarla a "cualquier categoría de mantenimiento".
- **[Precio de lista distinto del de servicios de la categoría]** → Es lo que pide la tarea. La
  configuración graba el precio de lista en `IMPORTE`, `CUOTAS_PERIODICAS_SERVICIOS` y
  `CONFIG_CUOTAS_PER_FECHAIMPORTE`, y con `USAR_PRECIOS_CATEGORIA = 0` el primer cargo y las cuotas
  anuales parten de la misma base.
- **[No hay datos de prueba en DESARROLLO]** → La estructura y el JS se prueban en DESARROLLO. El
  circuito se prueba en Tepic: el desarrollador invoca los SP en una transacción que después revierte,
  nunca el agente con `query_database`.
- **[Tandas grandes]** → El BLOB no tiene límite práctico. Si la búsqueda es lenta, se revisan los
  índices de `COSTOS_PARCELAS.COD_PARCELA` y `CONTRATOS_PARCELAS.COD_PARCELA` (tarea 2.1).

## Migration Plan

1. Escribir los tres SP en `db-scripts/mantenimiento_criptas/pendientes/`.
2. Con confirmación del desarrollador, aplicarlos en DESARROLLO y mover los scripts a `aplicados/`.
3. Crear los webservices, los controles y los eventos, y compilar.
4. Aplicar en Tepic con los mismos scripts. Antes, el desarrollador corre en Tepic las verificaciones
   de la tarea 1.1. Orden de la versión del 2026-10-01: primero `PROC_INS_MANT_CRIPTAS_MASIVO` (v3)
   y después `PRV_GET_CRIPTA_INI_MANT` (v2), porque la v2 del privado quita salidas que la v2 del
   alta todavía lee.

Rollback: `DROP PROCEDURE` de los tres SP y quitar del formulario los webservices linkeados. Los datos
que haya creado se identifican por `MENSAJES_CLIENTES.MENSAJE STARTING WITH 'Alta masiva de
mantenimiento de cripta'`, que lleva el `COD_CONFIGURACION` en el texto, y por las configuraciones
con `DESCRIPCION` `'Mantenimiento PARC: ...'` y `FECHA_HORA_CARGA` del día de la tanda (el aviso
lleva un texto propio, distinto del del alta individual, justamente para poder identificarlos).

## Open Questions

- ¿El vencimiento de la cuota 1 es el 31/12 (Decisión 5) o el último día del mes de inicio? Se deja
  el 31/12, igual que el alta individual, que vence la cuota al final de su período. Cambiarlo es
  una línea del SP y no afecta la spec.

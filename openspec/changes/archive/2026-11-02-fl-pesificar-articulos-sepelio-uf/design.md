## Context

Ver `proposal.md` - Why. Resumen técnico de lo ya verificado contra la base real de PLENITEST:

- `CALL_CENTER_LLAMADAS_ARTICULOS` (no `CC_LLAMADAS_ARTICULOS`, que existe pero no tiene ninguna
  referencia real) es la tabla de artículos de llamada. El alta real de una fila nueva la hace
  `PROC_INSERT_CALL_CEN_ART` (webservice `Insertar_Art_Llamada`), llamado desde dos puntos del JS de
  `llamada_art`: `agregarIndividual()` en `FORM_SCRIPTS.js` (alta individual, recibe
  `COD_LISTA_PRECIO_ARTICULO`) y `CONTROL_FORM_10038949_CLICK.js` (alta masiva al aplicar un plan de
  venta modelo, recibe `COD_PLAN_VENTA_MODELO`); el procedure recibe ambos parámetros como input pero
  hoy no resuelve moneda. `PROC_REEMPLAZAR_ART_CALL_CEN` (`reemplazoDeArticulo()`) también inserta una
  fila nueva al reemplazar un artículo (anula el viejo, inserta el nuevo con `PRECIO_UNIT_NUEVO`),
  recibiendo solo `COD_LISTA_PRECIO_ARTICULO`. `PROC_SET_ART_LLAMADA` NO es el alta: es un `UPDATE` que
  ajusta precio/cantidad/descuento de una fila ya existente (identificada por `COD_LLAMADA`+`ORDEN`), y
  ya joinea `LISTAS_PRECIOS_ARTICULOS LP`/`DET_LISTAS_PRECIOS_ARTICULOS DLP` vía el
  `COD_LISTA_PRECIO_ARTICULO` de esa fila.
- `SERVICIO_SEPELIO_ARTICULOS` recibe altas por tres vías, igual que `CALL_CENTER_LLAMADAS_ARTICULOS`
  en `llamada_art`: alta individual vía webservice `Insertar_Art_Ind` (usado tanto en `funeraria_art`
  como en `llamada_art`), que llama a `PROC_INGRESO_ARTS_SERVICIO_SEP` — NO recibe
  `COD_LISTA_PRECIO_ARTICULO` como parámetro, pero sí recibe `COD_PLAN_VENTA_MODELO`, y
  `PLANES_VENTAS_MODELOS.COD_MONEDA` es `NOT NULL` — esa es la fuente de moneda para esta vía; alta
  masiva por plan de venta modelo vía webservice `Insertar_Art_Sep_Plan` (`BTNAGREGAR_CLICK.js`), que
  llama a `PROC_INSERT_ART_SSEP_X_PLA_MOD2` — recibe `COD_PLAN_VENTA_MODELO` directo, mismo criterio
  que la vía individual; y reemplazo de artículo vía webservice `PROC_REEMPLAZAR_ART_SERV_SEP`
  (`reemplazoDeArticulo()`) — a diferencia de su par en `llamada_art`
  (`PROC_REEMPLAZAR_ART_CALL_CEN`), este NO recibe `COD_LISTA_PRECIO_ARTICULO` ni
  `COD_PLAN_VENTA_MODELO` como parámetro; como el JS solo permite reemplazar artículos de
  contrato/previsión (ya exige `COD_PLAN_VENTA_MODELO` en la fila vieja), la moneda se resuelve
  leyendo ese `COD_PLAN_VENTA_MODELO` de la fila vieja (agregando esa columna al `SELECT` que el
  procedure ya hace sobre la fila anulada, sin parámetro nuevo). Ninguno de estos dos últimos
  webservices está declarado hoy en `dependencias/dependencias.json` del formulario (dependencia
  faltante preexistente, fuera de alcance linkearla salvo pedido explícito del desarrollador).
- `MONEDAS` hoy solo tiene PESOS (`COD_MONEDA=1`, cotización fija 1) y Dólares (`COD_MONEDA=2`).
  `PROC_COTIZAR_MONEDA` y `DATOS_MONEDA(COD_MONEDA, FECHA)` ya resuelven correctamente el histórico
  por vigencia (`DET_MONEDAS.FECHA_VIG_INICIO <= fecha`, la más reciente), aunque `DET_MONEDAS` está
  vacía en esta instancia hoy.
- El traslado de valor entre artículos (`PROC_TRASL_VALOR_ART_LLAMADA` para llamada,
  `PROC_TRASL_VALOR_ART_SEP` para servicio confirmado) combina los montos de dos artículos de la misma
  cobertura. `PROC_TRASL_VALOR_ART_SEP` no valida hoy que ninguno de los dos esté facturado
  (`NRO_COMPROBANTE IS NULL`) antes de trasladar — gap preexistente que se corrige en este change
  porque se está tocando ese procedure de todos modos.
- El monto a facturar se calcula hoy en `LIST_COBERTURA_ART_A_FACTURAR` (comentario en el propio
  procedure: "Usado desde Facturacion de Serv Sepelio") a partir del `TOTAL` ya pesificado del
  artículo — no distingue moneda.

## Goals / Non-Goals

**Goals:**
- Un solo mecanismo de pesificación, sin ninguna condición de "cliente chileno" ni de moneda
  particular: toda moneda no-local se trata igual. La moneda corriente no persiste `COD_MONEDA`/
  `COTIZACION` (quedan `NULL`) — no es un caso trivial que se escribe, es el caso que no se escribe.
- No romper la firma de ningún procedure existente (`PROC_SET_ART_LLAMADA`,
  `PROC_INSERT_CALL_CEN_ART`, `PROC_REEMPLAZAR_ART_CALL_CEN`, `PROC_INGRESO_ARTS_SERVICIO_SEP`,
  `PROC_INSERT_ART_SSEP_X_PLA_MOD2`, `PROC_REEMPLAZAR_ART_SERV_SEP`, `PROC_TRASL_VALOR_ART_LLAMADA`,
  `PROC_TRASL_VALOR_ART_SEP`) — toda la información de moneda se resuelve con datos que esos
  procedures ya reciben o ya joinean.
- Corregir, de paso, el gap de no-facturado en `PROC_TRASL_VALOR_ART_SEP`.

**Non-Goals:**
- Alta de UF como moneda en `MONEDAS`/`DET_MONEDAS` — el cliente que solicita el change ya la tiene
  dada de alta en su base; no es un entregable de este change. Solo en PLENITEST (sin ese dato) se crea
  aparte como fixture de prueba, en `db-scripts/funeraria_art/datos-prueba/`, fuera del flujo
  `pendientes/`→`aplicados/`.
- De dónde sale la cotización UF día a día (carga manual o por webservice externo) — queda fuera de
  alcance, se asume una tarea aparte.
- Cambios en la lógica de Dólares u otras monedas ya soportadas.
- Identificar y modificar el procedure exacto que persiste el comprobante de facturación (ver Open
  Questions) — el requirement de recotización aplica al cálculo del monto, independientemente de qué
  procedure lo persista finalmente.

## Decisions

### 1. Resolución de `COD_MONEDA` sin agregar parámetros nuevos
- En `PROC_SET_ART_LLAMADA`: `COALESCE(DLP.COD_MONEDA, LP.COD_MONEDA, :MONEDA_COR)`, usando el join a
  `LISTAS_PRECIOS_ARTICULOS`/`DET_LISTAS_PRECIOS_ARTICULOS` que el procedure ya tiene. Este valor
  resuelto se usa para decidir si corresponde persistir (ver Decisión 2): si coincide con `MONEDA_COR`
  no se escribe nada; si difiere, se escribe junto con la cotización de `PROC_COTIZAR_MONEDA`.
  Alternativa descartada: agregar `COD_MONEDA` como parámetro de entrada — innecesario, el dato ya es
  alcanzable desde lo que el procedure ya recibe (`COD_LISTA_PRECIO_ARTICULO`), y agregar un parámetro
  es un cambio de firma de riesgo ALTO.
- En `PROC_INGRESO_ARTS_SERVICIO_SEP`: `COALESCE((SELECT COD_MONEDA FROM PLANES_VENTAS_MODELOS WHERE
  COD_PLAN_VENTA_MODELO = :COD_PLAN_VENTA_MODELO), :MONEDA_COR)`. Si no hay plan de venta asociado, la
  moneda resuelta es la moneda corriente del sistema — mismo criterio de persistencia que arriba, y
  mismo comportamiento actual sin cambios (no se escribe nada en ese caso).
  Alternativa descartada: agregar `COD_LISTA_PRECIO_ARTICULO` como parámetro nuevo — mismo motivo que
  arriba, y además este procedure es compartido por dos formularios (`funeraria_art` y `llamada_art`
  vía `Insertar_Art_Ind`), lo que hubiera obligado a tocar el JS de ambos.
- En `PROC_INSERT_ART_SSEP_X_PLA_MOD2` (alta masiva por plan de venta modelo en
  `SERVICIO_SEPELIO_ARTICULOS`): mismo criterio que `PROC_INGRESO_ARTS_SERVICIO_SEP` —
  `COALESCE((SELECT COD_MONEDA FROM PLANES_VENTAS_MODELOS WHERE COD_PLAN_VENTA_MODELO =
  :COD_PLAN_VENTA_MODELO), :MONEDA_COR)` — ya que recibe `COD_PLAN_VENTA_MODELO` directo como
  parámetro.
- En `PROC_REEMPLAZAR_ART_SERV_SEP` (reemplazo de artículo en `SERVICIO_SEPELIO_ARTICULOS`): no recibe
  `COD_LISTA_PRECIO_ARTICULO` ni `COD_PLAN_VENTA_MODELO` como parámetro de entrada, a diferencia de su
  par en `llamada_art`. Se resuelve leyendo `COD_PLAN_VENTA_MODELO` de la fila vieja (agregando esa
  columna al `SELECT` que el procedure ya hace sobre `SERVICIO_SEPELIO_ARTICULOS` antes de anularla) y
  aplicando `COALESCE((SELECT COD_MONEDA FROM PLANES_VENTAS_MODELOS WHERE COD_PLAN_VENTA_MODELO =
  :COD_PLAN_VENTA_MODELO_VIEJO), :MONEDA_COR)`. Válido porque el JS ya restringe el reemplazo a
  artículos de contrato/previsión, que siempre tienen `COD_PLAN_VENTA_MODELO` asociado.
  Alternativa descartada: copiar `COD_MONEDA`/`COTIZACION` tal cual de la fila vieja a la nueva — no
  sirve porque el artículo de reemplazo es uno distinto, que puede tener su propio plan/moneda; igual
  que `PROC_REEMPLAZAR_ART_CALL_CEN`, se resuelve la moneda del artículo NUEVO, no se copia la del
  viejo.
- En `PROC_INSERT_CALL_CEN_ART` (alta real de artículo de llamada, individual y por plan de venta
  modelo): combina las dos fuentes ya recibidas como parámetro —
  `COALESCE(DLP.COD_MONEDA, LP.COD_MONEDA` (mismo join por `COD_LISTA_PRECIO_ARTICULO` que
  `PROC_SET_ART_LLAMADA`), `(SELECT COD_MONEDA FROM PLANES_VENTAS_MODELOS WHERE
  COD_PLAN_VENTA_MODELO = :COD_PLAN_VENTA_MODELO)`, `:MONEDA_COR)`. El alta individual
  (`agregarIndividual()`) solo llega con `COD_LISTA_PRECIO_ARTICULO`; el alta masiva por plan de venta
  (`CONTROL_FORM_10038949_CLICK`) solo llega con `COD_PLAN_VENTA_MODELO` — el `COALESCE` cubre ambos
  casos con la misma lógica, sin necesidad de distinguir el origen del alta dentro del procedure.
- En `PROC_REEMPLAZAR_ART_CALL_CEN` (reemplazo de artículo de llamada): mismo criterio pero solo con
  `COD_LISTA_PRECIO_ARTICULO` (no recibe `COD_PLAN_VENTA_MODELO`) —
  `COALESCE(DLP.COD_MONEDA, LP.COD_MONEDA, :MONEDA_COR)`, pesificando `PRECIO_UNIT_NUEVO` y guardando
  `COD_MONEDA`/`COTIZACION` en la fila nueva (reemplazante); la fila vieja (anulada) no se modifica.

### 2. Guardar `COD_MONEDA` y `COTIZACION` solo para monedas no-locales
Cuando la moneda resuelta del artículo coincide con `MONEDA_COR`, `COD_MONEDA` y `COTIZACION` quedan
`NULL` — no se escribe ningún valor, ni siquiera el trivial `COD_MONEDA=MONEDA_COR`/`COTIZACION=1`.
Motivo: evita backfill de las tablas históricas (`SERVICIO_SEPELIO_ARTICULOS`/
`CALL_CENTER_LLAMADAS_ARTICULOS`) — un `NULL` representa "moneda corriente" tanto para las filas
cargadas antes de este change como para las altas nuevas en esa moneda, sin necesitar migrar datos
existentes. Cualquier lectura posterior de estas columnas (traslado, facturación, reportes) debe tratar
`NULL` como "moneda corriente, cotización 1" vía `COALESCE`, nunca como dato faltante.
Alternativa descartada: guardar siempre, incluido el caso trivial `COD_MONEDA=MONEDA_COR`,
`COTIZACION=1` — exigía o bien `DEFAULT`/`NOT NULL` en el `ALTER TABLE` (para que Firebird backfillee
las filas existentes) o un backfill explícito, una migración de mayor riesgo sobre tablas con ~90/~28
consumidores, para un dato que en el caso trivial no aporta nada funcional.

### 3. `MONEDA_COR` se resuelve desde `CONFIGURACION_GENERAL`, nunca se asume `COD_MONEDA=1`
`COD_MONEDA=1` es un dato de esta base (`MONEDAS` solo tiene PESOS=1 y Dólares=2 en PLENITEST hoy), no
una constante de la plataforma: otra base de cliente puede tener otro `COD_MONEDA` como moneda
corriente. Cada procedure que necesita el caso trivial (alta de artículo) o comparar monedas (traslado,
facturación) resuelve `MONEDA_COR` una sola vez con
`SELECT VALOR_NUMERICO FROM CONFIGURACION_GENERAL WHERE MACRO = 'MONEDA_COR'` y usa esa variable tanto
para decidir si persiste `COD_MONEDA`/`COTIZACION` (Decisión 2) como para resolver la moneda efectiva de
un artículo con `COD_MONEDA NULL` en la validación de "misma moneda" de
`PROC_TRASL_VALOR_ART_SEP`/`PROC_TRASL_VALOR_ART_LLAMADA` (Decisión 4) y en el cálculo de recotización de
facturación (Open Question de facturación).
Alternativa descartada: dejar el literal `1` como estaba — funciona hoy en PLENITEST porque coincide con
`MONEDA_COR`, pero es un supuesto frágil que rompería en cualquier base de cliente donde la moneda
corriente no sea `COD_MONEDA=1`.

### 4. Traslado de valor: exigir misma moneda efectiva y recotizar a la cotización más reciente
La comparación de moneda entre origen y destino se hace sobre la moneda EFECTIVA de cada artículo
(`COALESCE(COD_MONEDA, MONEDA_COR)`), no sobre el valor crudo de la columna — así dos artículos con
`COD_MONEDA NULL` (ambos en moneda corriente) siguen considerándose la misma moneda. Si la moneda
efectiva difiere (incluido el caso `NULL` contra un `COD_MONEDA` no-`NULL`, que son monedas distintas),
es un error de operación y se rechaza. Si coincide:
- Si ambas son la moneda corriente (ambas `NULL`), el traslado procede igual que hoy: se suman los
  montos, sin tocar `COD_MONEDA`/`COTIZACION` (quedan `NULL` en el destino, consistente con la
  Decisión 2).
- Si ambas son la misma moneda no-local, el monto combinado se recotiza a la cotización más reciente de
  esa moneda (en vez de preservar cualquiera de las dos cotizaciones originales) y el destino queda con
  `COD_MONEDA`/`COTIZACION` explícitos, porque en este punto el artículo todavía no está facturado
  (estructuralmente imposible en `CALL_CENTER_LLAMADAS_ARTICULOS`, validado explícitamente en
  `SERVICIO_SEPELIO_ARTICULOS` agregando el chequeo de `NRO_COMPROBANTE IS NULL` que hoy falta en
  `PROC_TRASL_VALOR_ART_SEP`).

### 5. Recotización persistida antes de facturar: procedure nuevo invocado desde `PROC_CREAR_FACT_DE_COBERTURA`
En vez de recotizar al vuelo sólo en `LIST_COBERTURA_ART_A_FACTURAR` (enfoque anterior, script
`db-scripts/facturacion_serv_sepelio/pendientes/01-list-cobertura-art-a-facturar-recotizacion.sql`,
limitado a `TOTAL_AGREGADO_ENTIDAD`/CASO '3' y sin persistir nada), se agrega un procedure nuevo
(nombre a definir, ej. `PROC_RECOTIZAR_ART_COBERTURA`) que:
- Recorre `SERVICIO_SEPELIO_ARTICULOS` con `ANULADO=0` y (`ORDEN_ENTIDAD_PAGA = :ORDEN_COBERTURA` OR
  `ORDEN_SERVSEP_ENTIDAD = :ORDEN_COBERTURA`) para el `COD_SERVICIO_SEPELIO` dado — ambos grupos
  (detalle normal y "agregados a la entidad"), filtrando `COD_MONEDA IS NOT NULL` (sólo artículos en
  moneda no-local, mismo criterio que el resto del change).
- Para cada uno: reconstruye el monto en moneda extranjera (`MONTO / COTIZACION` guardada), obtiene la
  cotización vigente a `CURRENT_DATE` (`DATOS_MONEDA`/`PROC_COTIZAR_MONEDA`) y hace
  `UPDATE SERVICIO_SEPELIO_ARTICULOS SET MONTO = ..., COTIZACION = ...` con el monto recotizado.
  **Nota (confirmada en DESARROLLO al implementar, 2026-10-30):** `TOTAL` es `COMPUTED BY
  (MONTO * CANTIDAD) - DESCUENTO` — no admite `UPDATE` directo (Firebird rechaza con "Attempted
  update of read-only column"); por eso se recotiza `MONTO` y `TOTAL` se recalcula solo. Mismo
  criterio que ya usan correctamente los procedures de las secciones 4/5 (pesifican `MONTO`/
  `PRECIO_UNIT`, nunca `TOTAL`).
- Recalcula `SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE` para seguir cumpliendo
  `MONTO_CUBRE - DESCUENTO = SUM(TOTAL recotizado de los artículos de esa cobertura)` — el mismo
  invariante que ya exige `PROC_VALIDAR_FACT_DE_COBERTURA` (paso 6, confirmado leyendo su DDL en
  PLENITEST). `DESCUENTO` no se toca (viene del catálogo `COBERTURAS_ARTICULOS_FACTURAR`, en moneda
  local, fuera de alcance de este change).
- Se invoca desde `PROC_CREAR_FACT_DE_COBERTURA`, **antes** de la llamada ya existente a
  `PROC_VALIDAR_FACT_DE_COBERTURA` (primera sentencia ejecutable hoy de ese procedure) — así la
  validación y la facturación operan sobre valores ya recotizados y persistidos, sin tocar la firma
  de ninguno de los dos procedures ni la lógica interna de `LIST_COBERTURA_ART_A_FACTURAR` (que deja
  de necesitar recotizar nada al vuelo, porque lee `SERVICIO_SEPELIO_ARTICULOS.TOTAL` ya actualizado).
- **Reemplaza** el alcance de la task 6.1 / script `01-list-cobertura-art-a-facturar-recotizacion.sql`:
  ese script queda descartado (no se ejecuta) en favor de este procedure nuevo.
Alternativa descartada: recotizar sólo al leer en `LIST_COBERTURA_ART_A_FACTURAR` (enfoque anterior)
— no persiste el nuevo valor, por lo que `PROC_VALIDAR_FACT_DE_COBERTURA` (que lee
`SERVICIO_SEPELIO_ARTICULOS.TOTAL`/`SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE` directo de tabla, no vía
`LIST_COBERTURA_ART_A_FACTURAR`, y es el procedure que ya exige esa igualdad) seguiría viendo montos
desactualizados; el dato tiene que estar persistido antes de validar, no sólo recalculado al mostrarlo
en pantalla.

## Risks / Trade-offs

- [Riesgo] En PLENITEST, `DET_MONEDAS` está vacía hoy (no tiene UF dada de alta, a diferencia de la
  base del cliente real) — si el fixture de prueba de PLENITEST (`datos-prueba/`, ver Non-Goals) no
  carga también la vigencia de UF, `PROC_COTIZAR_MONEDA` cae silenciosamente a cotización 1 (ver
  `PROC_COTIZAR_MONEDA`: `IF (COTIZACION = 0) THEN COTIZACION = 1`, y `DATOS_MONEDA` devuelve NULL si no
  hay vigencia, lo que termina en el mismo fallback), y las pruebas en PLENITEST no detectarían una
  recotización real → **Mitigación**: el fixture de PLENITEST debe incluir tanto el alta en `MONEDAS`
  como al menos una fila de vigencia en `DET_MONEDAS`. Antes de habilitar en la base del cliente,
  confirmar con el desarrollador que su `DET_MONEDAS` ya tiene vigencia cargada para UF (no es tarea de
  este change crearla, solo verificarla).
- [Riesgo] `SERVICIO_SEPELIO_ARTICULOS` es leída por ~90 procedures/vistas (comisiones, reportes de
  ventas, órdenes de compra). Agregar columnas es de bajo riesgo estructural, pero un reporte que
  consolide montos de varios clientes podría mezclar pesos ya convertidos de distintas monedas sin
  distinguirlos → **Mitigación**: no se identificó un caso concreto en esta exploración; queda fuera
  de alcance salvo que aparezca uno puntual durante la implementación.
- [Riesgo] `PROC_LLAMADA_A_SERVICIO_SEP` (conversión de llamada a servicio confirmado) no fue
  auditado en profundidad — si no traslada `COD_MONEDA`/`COTIZACION` del artículo de llamada al
  artículo de servicio ya confirmado, se perdería la pesificación original en esa transición →
  **Mitigación**: ver Open Questions.
- [Riesgo] `JKMT_AJUSTE_LLAMADAS_ART_CUB` y `JKMT_AJUSTE_FUNERARIA_ART_CUB` recalculan `TOTAL` por
  cobertura — si no son conscientes de `COD_MONEDA`/`COTIZACION`, un ajuste de cobertura podría
  recalcular montos sin respetar la pesificación → **Mitigación**: ver Open Questions.
- [Riesgo, mitigado por Decisión 5] En `LIST_COBERTURA_ART_A_FACTURAR`, el `CASO '1'`/`'2'` (factura
  por cobertura o por detalle de servicio) reparte un monto EXTERNO fijo
  (`SERVICIO_SEPELIO_ENTIDADES.MONTO_CUBRE`) proporcionalmente entre artículos. Si dentro de un mismo
  grupo de reparto conviven artículos en distintas monedas con cotizaciones históricas distintas, la
  proporción quedaría distorsionada → **Mitigación**: con la Decisión 5, el procedure nuevo recotiza y
  persiste `TOTAL`/`COTIZACION` de todos los artículos de la cobertura (y actualiza `MONTO_CUBRE` en
  consecuencia) antes de que `PROC_CREAR_FACT_DE_COBERTURA` valide/facture — para ese momento todos
  los artículos en moneda no-local comparten la misma cotización del día, eliminando la mezcla de
  cotizaciones distintas en el reparto. Queda un caso de borde menor: la pantalla de previsualización,
  si llama a `LIST_COBERTURA_ART_A_FACTURAR` directo sin pasar por `PROC_CREAR_FACT_DE_COBERTURA`,
  puede mostrar un monto desactualizado hasta el momento de confirmar (mismo riesgo que cualquier
  cambio de cotización entre abrir la pantalla y confirmar la factura).

## Open Questions

- ¿`PROC_LLAMADA_A_SERVICIO_SEP` necesita modificarse para trasladar `COD_MONEDA`/`COTIZACION` del
  artículo de llamada al artículo de servicio confirmado? Se resuelve durante la implementación
  revisando su cuerpo real; no cambia el enfoque general si la respuesta es sí, solo agrega una tarea.
- ¿`JKMT_AJUSTE_LLAMADAS_ART_CUB` y `JKMT_AJUSTE_FUNERARIA_ART_CUB` necesitan leer/preservar
  `COD_MONEDA`/`COTIZACION` al recalcular `TOTAL` por cobertura? Mismo criterio: se resuelve revisando
  su cuerpo real durante la implementación.
- **Resuelto (2026-10-30):** el procedure que persiste el comprobante al confirmar una factura de
  cobertura es `PROC_CREAR_FACT_DE_COBERTURA` (confirmado leyendo su DDL en PLENITEST) — llama primero
  a `PROC_VALIDAR_FACT_DE_COBERTURA` y después arma el detalle vía `LIST_COBERTURA_ART_A_FACTURAR`. Es
  el punto de invocación de la Decisión 5 (recotización persistida antes de validar/facturar).
- **Resuelto (2026-10-30), reemplaza la pregunta anterior sobre 6.1:** el riesgo de reparto con
  monedas mixtas en `CASO '1'`/`'2'` ya no depende de si existe o no ese caso en la práctica — queda
  cubierto en general por la Decisión 5 (recotización + actualización de `MONTO_CUBRE` antes de
  facturar). El script `db-scripts/facturacion_serv_sepelio/pendientes/01-list-cobertura-art-a-facturar-recotizacion.sql`
  queda descartado, pendiente de reescribirse según la Decisión 5 (procedure nuevo de recotización +
  el `ALTER`/ajuste correspondiente en `PROC_CREAR_FACT_DE_COBERTURA`) antes de pedir confirmación de
  ejecución al desarrollador.

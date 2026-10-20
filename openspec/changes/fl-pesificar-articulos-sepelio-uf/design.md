## Context

Ver `proposal.md` - Why. Resumen técnico de lo ya verificado contra la base real de PLENITEST:

- `CALL_CENTER_LLAMADAS_ARTICULOS` (no `CC_LLAMADAS_ARTICULOS`, que existe pero no tiene ninguna
  referencia real) es la tabla de artículos de llamada, alimentada por `PROC_SET_ART_LLAMADA`, que ya
  joinea `LISTAS_PRECIOS_ARTICULOS LP` y `DET_LISTAS_PRECIOS_ARTICULOS DLP` vía el
  `COD_LISTA_PRECIO_ARTICULO` del artículo.
- `SERVICIO_SEPELIO_ARTICULOS` recibe altas directas a través del webservice `Insertar_Art_Ind`
  (usado tanto en `funeraria_art` como en `llamada_art`), que llama a
  `PROC_INGRESO_ARTS_SERVICIO_SEP`. Este procedure NO recibe `COD_LISTA_PRECIO_ARTICULO` como
  parámetro, pero sí recibe `COD_PLAN_VENTA_MODELO`, y `PLANES_VENTAS_MODELOS.COD_MONEDA` es
  `NOT NULL` — esa es la fuente de moneda para esta vía de alta, sin tocar la firma del procedure.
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
  particular: toda moneda no-local se trata igual, incluida la local (que queda como caso trivial con
  cotización 1).
- No romper la firma de ningún procedure existente (`PROC_SET_ART_LLAMADA`,
  `PROC_INGRESO_ARTS_SERVICIO_SEP`, `PROC_TRASL_VALOR_ART_LLAMADA`, `PROC_TRASL_VALOR_ART_SEP`) —
  toda la información de moneda se resuelve con datos que esos procedures ya reciben o ya joinean.
- Corregir, de paso, el gap de no-facturado en `PROC_TRASL_VALOR_ART_SEP`.

**Non-Goals:**
- De dónde sale la cotización UF día a día (carga manual o por webservice externo) — queda fuera de
  alcance, se asume una tarea aparte.
- Cambios en la lógica de Dólares u otras monedas ya soportadas.
- Identificar y modificar el procedure exacto que persiste el comprobante de facturación (ver Open
  Questions) — el requirement de recotización aplica al cálculo del monto, independientemente de qué
  procedure lo persista finalmente.

## Decisions

### 1. Resolución de `COD_MONEDA` sin agregar parámetros nuevos
- En `PROC_SET_ART_LLAMADA`: `COALESCE(DLP.COD_MONEDA, LP.COD_MONEDA, 1)`, usando el join a
  `LISTAS_PRECIOS_ARTICULOS`/`DET_LISTAS_PRECIOS_ARTICULOS` que el procedure ya tiene.
  Alternativa descartada: agregar `COD_MONEDA` como parámetro de entrada — innecesario, el dato ya es
  alcanzable desde lo que el procedure ya recibe (`COD_LISTA_PRECIO_ARTICULO`), y agregar un parámetro
  es un cambio de firma de riesgo ALTO.
- En `PROC_INGRESO_ARTS_SERVICIO_SEP`: `COALESCE((SELECT COD_MONEDA FROM PLANES_VENTAS_MODELOS WHERE
  COD_PLAN_VENTA_MODELO = :COD_PLAN_VENTA_MODELO), 1)`. Si no hay plan de venta asociado, la moneda es
  pesos (comportamiento actual sin cambios).
  Alternativa descartada: agregar `COD_LISTA_PRECIO_ARTICULO` como parámetro nuevo — mismo motivo que
  arriba, y además este procedure es compartido por dos formularios (`funeraria_art` y `llamada_art`
  vía `Insertar_Art_Ind`), lo que hubiera obligado a tocar el JS de ambos.

### 2. Guardar `COD_MONEDA` y `COTIZACION` siempre, no solo para monedas no-locales
Evita cualquier rama condicional por cliente o por moneda. El caso "pesos" quea como caso trivial de
la regla general (`COD_MONEDA=1`, `COTIZACION=1`), sin tocar el comportamiento actual para ningún
cliente que no use otra moneda.

### 3. Traslado de valor: exigir misma moneda y recotizar a la cotización más reciente
Cuando se traslada valor entre dos artículos, ambos deben tener el mismo `COD_MONEDA` (si difieren, es
un error de operación — no tiene sentido mezclar monedas en un solo artículo). Si coinciden, el monto
combinado se recotiza a la cotización más reciente en lugar de preservar cualquiera de las dos
cotizaciones originales, porque en este punto el artículo todavía no está facturado (estructuralmente
imposible en `CALL_CENTER_LLAMADAS_ARTICULOS`, validado explícitamente en
`SERVICIO_SEPELIO_ARTICULOS` agregando el chequeo de `NRO_COMPROBANTE IS NULL` que hoy falta en
`PROC_TRASL_VALOR_ART_SEP`).

## Risks / Trade-offs

- [Riesgo] `DET_MONEDAS` está vacía hoy — si no se carga la vigencia de UF antes de poner esto en
  producción, `PROC_COTIZAR_MONEDA` cae silenciosamente a cotización 1 (ver `PROC_COTIZAR_MONEDA`:
  `IF (COTIZACION = 0) THEN COTIZACION = 1`, y `DATOS_MONEDA` devuelve NULL si no hay vigencia, lo que
  termina en el mismo fallback) → **Mitigación**: dejar explícito en tasks.md que la carga de la
  vigencia inicial de UF en `DET_MONEDAS` es un prerequisito de habilitación, no solo un dato de
  catálogo.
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

## Open Questions

- ¿`PROC_LLAMADA_A_SERVICIO_SEP` necesita modificarse para trasladar `COD_MONEDA`/`COTIZACION` del
  artículo de llamada al artículo de servicio confirmado? Se resuelve durante la implementación
  revisando su cuerpo real; no cambia el enfoque general si la respuesta es sí, solo agrega una tarea.
- ¿`JKMT_AJUSTE_LLAMADAS_ART_CUB` y `JKMT_AJUSTE_FUNERARIA_ART_CUB` necesitan leer/preservar
  `COD_MONEDA`/`COTIZACION` al recalcular `TOTAL` por cobertura? Mismo criterio: se resuelve revisando
  su cuerpo real durante la implementación.
- ¿Cuál es el procedure exacto que persiste el comprobante al confirmar una factura de servicio de
  sepelio (más allá de `LIST_COBERTURA_ART_A_FACTURAR`, que solo calcula el monto a mostrar/proponer)?
  No cambia el requirement de recotización en sí (que aplica al cálculo del monto), pero sí qué
  procedure puntual hay que tocar para que ese monto recotizado efectivamente quede en el comprobante
  emitido.

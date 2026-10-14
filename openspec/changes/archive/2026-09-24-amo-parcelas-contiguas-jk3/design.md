## Context

Ver `proposal.md` - Why. Contexto técnico relevante para el diseño:

- `PROC_DATOS_PARCELAS_CONTIGUAS2` es un SP **selectable** (se recorre solo hacia adelante) que
  siempre devuelve 36 filas (`FILA`/`COLUMNA` 0..5), caro de ejecutar (~200 consultas internas vía
  `PROC_DATOS_LEG_PARCELA`/`PROC_DATOS_PARCELA`). No se modifica ni se reimplementa su lógica de
  vecindad.
- La vista chica (3x3) es, celda a celda, el recorte de 3x3 centrado en el origen dentro de la
  matriz 6x6 que ya devuelve `PROC_DATOS_PARCELAS_CONTIGUAS2` — verificado contra datos reales
  (parcela `AMI-B-05-001`, `COD_PARCELA=93150220`). El SP chico existente
  (`PROC_DATOS_PARCELAS_CONTIGUAS`) no se reutiliza: además de no hacer falta, tiene un bug de
  parseo de legajo para los 1.248 legajos de Ceibenos con letra de 2 caracteres.
- `ESTADOS_PARCELA.COLOR_WEB` mezcla tres formatos de carga (hex sin `#`, hex con `#` ya incluido,
  `TColor` decimal) y debe normalizarse siempre a `#rrggbb`. `ESTADOS_PARCELA.COLOR` (TColor BGR de
  Delphi, con valores negativos de colores de sistema) no sirve para web y no se usa.
- No existe hoy ningún formulario de parcelas/mapas montado en `JK3-ADA/Forms`; el formulario se
  crea de cero.

## Goals / Non-Goals

**Goals:**
- Un único SP nuevo que sirva ambas vistas (chica/grande) y ambos modos de color, sin duplicar
  lógica de vecindad ya resuelta en `PROC_DATOS_PARCELAS_CONTIGUAS2`.
- Dejar el SP preparado, a nivel de estructura, para incorporar más adelante una fuente de datos
  distinta para otro país sin tocar la parte de emisión (recorte/color/contrato de error).
- No alterar en absoluto el comportamiento de los formularios Delphi ni de los SPs que hoy consumen.

**Non-Goals:**
- Resolver el hardcodeo `IF COD_ZONA_PARQUE = 100` de `PROC_DATOS_PARCELAS_CONTIGUAS2` o modelar
  layout de manzana por parque (parque ALTAMIZALES, lotes fuera del modelo 2x2). Se deja como
  extensión futura habilitada por el diseño en dos mitades, no como parte de este change.
  Ver proposal.md - Fuera de alcance para el detalle de qué parques/lotes quedan sin cubrir.
- Sanear legajos con formato sucio (espacio inicial, prefijo "Parcela ").

## Decisions

### D1. SP adaptador de solo lectura, en dos mitades, con tabla `SEMI_` intermedia

`PROC_DATOS_PARCELAS_CONTIG_JK3` se implementa en dos partes dentro del mismo cuerpo de SP:

1. **Llenar**: obtiene `TRANSACCION` de `GEN_TRANSACCION_SEMI` (generador compartido, no uno
   nuevo), recorre `PROC_DATOS_PARCELAS_CONTIGUAS2` una única vez e inserta las 36 filas en
   `SEMI_PARCELAS_CONTIG`.
2. **Emitir**: hace `SELECT` declarativo sobre esa `TRANSACCION`, aplicando recorte por `VISTA_IN`,
   color por `PINTAR_IN`, cálculo de `ES_ORIGEN`/`ES_MISMA_MANZANA` y el contrato
   `RESULTADO`/`MENSAJE_ERROR`.

**Por qué una tabla intermedia y no una sola pasada:** para recortar a 3x3 hace falta conocer la
celda del origen *antes* de emitir filas, y un SP selectable solo se recorre hacia adelante — no se
puede "mirar atrás" sin materializar el resultado. Alternativa descartada: deducir la celda del
origen con un `CASE` sobre el número de lote, evitando la tabla `SEMI_`; se descartó porque
reintroduce el mismo hardcodeo `IF COD_ZONA_PARQUE = 100` de `PROC_DATOS_PARCELAS_CONTIGUAS2` que
el diseño busca no propagar a un SP nuevo.

**Por qué separar en dos mitades (en vez de un único bloque):** es el punto de extensión para
cuando se agreguen particularidades de otro país — en ese momento se toca solo la mitad "llenar"
(la fuente de datos), y la mitad "emitir" (vista, color, flags, contrato de error) queda intacta.
No hay un segundo país en alcance todavía; esta es una decisión estructural para no tener que
re-tocar la lógica de emisión cuando aparezca.

**Precedente de patrón `SEMI_` + `INSERT` dentro de un SP selectable expuesto como webservice:**
`CANTIDAD_STOCK_AJUSTE_LOTE_JK3` (webservice `DATASET_PROCEDURE` cod. 111121144) ya hace
`INSERT INTO SEMI_` y está en producción; hay 8 SPs selectables más con el mismo patrón en esta
base. No hay riesgo de transacción de solo lectura.

### D2. Naming del SP: se sigue el prefijo `PROC_DATOS_` de la familia existente, no el catálogo genérico `PROC_GET_`

`firebird-conventions` cataloga `PROC_GET_` para "consulta simple" y no lista `PROC_DATOS_` como
prefijo estándar. Se decide **mantener `PROC_DATOS_PARCELAS_CONTIG_JK3`** en vez de renombrar a
`PROC_GET_PARCELAS_CONTIG_JK3`, porque el SP es un adaptador dentro de la misma familia ya
establecida en esta base (`PROC_DATOS_PARCELAS_CONTIGUAS`, `PROC_DATOS_PARCELAS_CONTIGUAS2`,
`PROC_DATOS_LEG_PARCELA`, `PROC_DATOS_PARCELA`) — consistencia con los SPs hermanos que consume y
con los que convive pesa más que alinear a la convención genérica para este caso puntual. El nombre
tiene 30 caracteres, dentro del límite de 31 de Firebird 3.

La tabla `SEMI_PARCELAS_CONTIG` (20 caracteres) sigue el patrón `SEMI_` estándar sin ambigüedad.

### D3. Contrato `RESULTADO`/`MENSAJE_ERROR` aplica porque el SP es invocado directamente por el webservice

Según `firebird-conventions`, el contrato aplica a SPs invocados directamente por la app externa
(sin otro SP intermedio) — es exactamente el caso: el webservice `DATASET_PROCEDURE` llama
directo a `PROC_DATOS_PARCELAS_CONTIG_JK3`. `RESULTADO` es `SMALLINT` simple (no se usa el dominio
`T_BOOLEAN`, siguiendo el mismo criterio que ya trae la tarea). No se crean excepciones `EX_*`
nuevas para este SP.

### D4. Render de la grilla: `HTMLBOX`/`CSSBOX` con CSS Grid, no `DATAGRID`

`DATAGRID` (tipo 19) está pensado para edición inline de filas de una tabla, no para un layout de
matriz 2D con fusión visual de celdas por manzana, resaltado de una celda puntual y separadores
gruesos entre bloques. `HTMLBOX` (tipo 29) + `CSSBOX` (tipo 31) con CSS Grid da control total del
layout con las 36 (o 9) celdas devueltas por el webservice, construido por JS de evento a partir
de la respuesta.

### D5. Cálculo de contraste de texto y normalización de color en capas distintas

La normalización de `COLOR_WEB` a `#rrggbb` (resolviendo los tres formatos mezclados en
`ESTADOS_PARCELA.COLOR_WEB`) se hace **en el SP**, no en JS — así el webservice siempre entrega un
color válido o NULL, y cualquier otro consumidor futuro del mismo SP no tiene que repetir esa
normalización. El cálculo de luminancia para decidir color de texto blanco/negro se hace **en JS**,
porque es una decisión puramente de presentación (no forma parte del contrato de datos del SP).

## Risks / Trade-offs

- **[Riesgo]** `PROC_DATOS_PARCELAS_CONTIGUAS2` es costoso (~200 consultas internas); el SP nuevo lo
  ejecuta una vez por búsqueda de parcela, igual que hoy hace el Delphi. → **Mitigación**: no se
  introduce ninguna llamada adicional a `CONTIGUAS2` respecto del comportamiento actual — el
  volcado a `SEMI_PARCELAS_CONTIG` es una única pasada, y las dos vistas (chica/grande) se resuelven
  con `SELECT`s declarativos sobre esa tabla en vez de volver a invocar `CONTIGUAS2`.
- **[Riesgo]** Confiar en el fallback de color para valores de `COLOR_WEB` que no parseen como hex
  de 6 dígitos puede ocultar datos mal cargados en `ESTADOS_PARCELA` en vez de superficie el
  problema. → **Mitigación**: el fallback resuelve la visualización sin romper el mapa; queda fuera
  de alcance de este change auditar/corregir la carga de `ESTADOS_PARCELA.COLOR_WEB`.
- **[Riesgo]** El diseño en dos mitades agrega una tabla `SEMI_` y una transacción extra respecto de
  un hipotético SP de una sola pasada. → **Mitigación**: es el mismo patrón ya probado en
  producción (`CANTIDAD_STOCK_AJUSTE_LOTE_JK3` y 8 SPs más), no es un mecanismo nuevo para esta
  base.

## Migration Plan

No aplica migración de datos. Es funcionalidad nueva (SP, tabla, webservice, formulario) que
convive con los dos formularios Delphi existentes sin reemplazarlos ni desactivarlos — no hay
rollback de datos que planear; revertir el change equivale a no publicar/deslinkear el formulario
nuevo. El DDL (tabla y SP) se aplica solo tras confirmación explícita del desarrollador, por fuera
de este paso de planificación (ver tasks.md).

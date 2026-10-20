## Context

Ver `proposal.md` -- `Why`/`What Changes`. El dato que decide si se abre el browser de lotes
(`USA_LOTE`) vive en `ARTICULOS`, pero quien lo necesita es JS de cliente (`cambioDeposito`) en el
momento del `onchange` del combo de depósito, sin acceso directo a la fila cruda de `ARTICULOS` en ese
punto -- solo a `dataGrilla[idx]`, poblada antes desde la respuesta de `Get_Art_Ser_Sep_EGS`
(`PROC_GET_ART_SERV_SEP_EG_ST`).

## Goals / Non-Goals

**Goals:**
- Que `cambioDeposito` pueda leer `USA_LOTE` del artículo de la fila sin una llamada de red adicional.
- Reusar el mismo patrón que ya existe en el procedure para `GENERA_LOTE_AUTOMATICO` (`LOTE_AUT`), en vez
  de introducir un mecanismo nuevo.

**Non-Goals:**
- Tocar la lógica de `PROC_CONTROL_STOCK` (stock negativo) -- es independiente de `USA_LOTE`.
- Dar de alta un ABM nuevo para editar `USA_LOTE` -- alcanza con que sea editable donde ya se edita el
  artículo.

## Decisions

- **Exponer `USA_LOTE` como columna de salida de `PROC_GET_ART_SERV_SEP_EG_ST`, no como llamada aparte.**
  El procedure ya hace `INNER JOIN ARTICULOS AR` y ya devuelve `LOTE_AUT = COALESCE(AR.GENERA_LOTE_AUTOMATICO, 0)`
  para la misma fila. Agregar `AR.USA_LOTE` a esa misma consulta es una columna más, sin nuevo JOIN ni
  I/O adicional.
  - *Alternativa descartada*: que `cambioDeposito` dispare un `WebserviceJKMT.Ejecutar` nuevo contra
    `ARTICULOS` al cambiar el depósito, para consultar `USA_LOTE` en el momento. Se descarta porque
    agrega una ida y vuelta de red por cada cambio de depósito para un dato que ya está disponible en
    el mismo dataset que arma la grilla.
- **Guardar `USA_LOTE` en `dataGrilla[idx]` al construir cada fila** (mismo punto donde hoy se arma
  `resultados[idx].ddlDep`, en `FORM_SCRIPTS.js`), y leerlo desde ahí dentro de `cambioDeposito` en vez
  de pasarlo como parámetro extra del `onchange` inline.
  - *Alternativa descartada*: agregar `USA_LOTE` como cuarto argumento de
    `cambioDeposito(this, ORDEN, COD_ARTICULO, USA_LOTE)` en el HTML generado. Funciona igual, pero
    duplica el dato entre el atributo `onchange` inline y `dataGrilla`; leer desde `dataGrilla[idx]`
    (ya indexable por `ORDEN`) evita esa duplicación y sigue el mismo criterio que el resto de la
    función usa para leer otros campos de la fila (`LOTE`, `COD_ARTICULO`).
- **Default `USA_LOTE = 1` para artículos de subgrupos que controlan stock
  (`SUBGRUPOS.ACTUALIZA_STOCK = 1`), vía script de `UPDATE` sobre `ARTICULOS` existentes.** Es
  exactamente el mismo filtro que ya usa `PROC_GET_ART_SERV_SEP_EG_ST`
  (`WHERE ... AND SG.ACTUALIZA_STOCK = 1`) para decidir qué artículos entran en `GRIDDETALLE` -- por lo
  tanto cubre el 100% de los artículos que hoy pueden aparecer en la grilla de este formulario, sin
  excepciones ni casos a revisar manualmente.
  - *Alternativa descartada*: dejar `USA_LOTE` en `NULL`/`false` por default y pedirle al desarrollador
    que revise caso por caso qué artículos migrar. Se descarta porque el filtro por subgrupo ya resuelve
    el caso general sin ambigüedad: el conjunto de artículos relevantes para este formulario ya está
    acotado por `SG.ACTUALIZA_STOCK = 1`, así que revisar caso por caso no aporta nada.

## Risks / Trade-offs

- [Artículos existentes sin `USA_LOTE` seteado (`NULL`) dejarían de abrir el browser de lotes de un día
  para el otro, aunque hoy dependan de esa selección manual] → Mitigado por el script de `UPDATE` (ver
  Decisions) que marca `USA_LOTE = 1` para todo artículo de un subgrupo que controla stock -- el mismo
  universo de artículos que hoy puede aparecer en `GRIDDETALLE`. Ningún artículo de este formulario
  queda con comportamiento no definido tras la migración.
- [El browser `BuscarLoteArticxDeposito` no está declarado en `dependencias/dependencias.json`] → Es
  preexistente a este change (ver `proposal.md` -- Impact), no se introduce ni se agrava acá. No se
  linkea de forma automática; queda para que el desarrollador confirme si corresponde.

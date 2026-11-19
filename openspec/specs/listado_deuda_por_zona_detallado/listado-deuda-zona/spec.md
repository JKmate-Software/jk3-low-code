# listado-deuda-zona Specification

## Purpose

Permite emitir el reporte de deuda por zona y por afiliado para un rango de fechas ingresado por
el usuario, sin cálculo de punitorio, garantizando primero que las cuotas periódicas de las
categorías elegidas estén generadas.

## Requirements

### Requirement: Emisión del reporte de deuda por zona
El sistema SHALL permitir emitir el reporte `listadoDeudaPorZonaDetallado.mrt` para el rango de
fechas cargado en `fecha_desde`/`fecha_hasta`, siempre sin filtrar por entidad convenio y sin
calcular punitorio, y filtrando por las categorías de cuota periódica seleccionadas en
`GRILLA_CATEGORIAS` cuando el usuario marcó una o más (vía el parámetro `FILTRO_CAT_CUOTAS`, con un
código de filtro propio de `TABLA_TEMPORAL_FILTRO` independiente del que usa la generación de cuotas
periódicas — ver capability `generacion-cuotas-periodicas-pendientes`). La emisión solo ocurre
después de que esa generación concluyó con éxito.

#### Scenario: Impresión sin categorías seleccionadas
- **WHEN** el usuario carga una fecha en `fecha_desde` y otra en `fecha_hasta`, no selecciona
  ninguna fila en `GRILLA_CATEGORIAS`, y hace click en `BTN_IMPRIMIR`
- **THEN**, una vez que la generación de cuotas periódicas pendientes concluye con éxito, el sistema
  ejecuta el reporte `listadoDeudaPorZonaDetallado.mrt`, alimentado por `PROC_LIST_PADRON_COBRANZA`
  (detalle por afiliado) y `PROC_PADRON_COB_RESUMEN` (resumen por zona), pasándoles `FECHA_DESDE` y
  `FECHA_HASTA` con los valores cargados, `FECHA_PUNITORIO` en `NULL`, y
  `COD_CAT_CUOTA_PERIODICA`/`COD_ENTIDAD_CONVENIO`/`FILTRO_CAT_CUOTAS` en `NULL`, abriéndolo en una
  pestaña nueva del navegador (`ReporteJKMT.stimulsoft(..., modal=false)`)

#### Scenario: Impresión con una o más categorías seleccionadas
- **WHEN** el usuario carga `fecha_desde`/`fecha_hasta`, selecciona una o más filas en
  `GRILLA_CATEGORIAS`, y hace click en `BTN_IMPRIMIR`
- **THEN**, una vez que la generación de cuotas periódicas pendientes concluye con éxito, el sistema
  genera un código de filtro propio para el reporte (`genfiltro` + `InsertTablaTempFiltro` por cada
  categoría seleccionada) y ejecuta el reporte pasándole ese código en `FILTRO_CAT_CUOTAS`, de modo
  que `PROC_LIST_PADRON_COBRANZA`/`PROC_PADRON_COB_RESUMEN` solo devuelven solicitudes de esas
  categorías

### Requirement: El filtro de categorías del reporte no interfiere con la generación de cuotas
El código de filtro que recibe el reporte (`FILTRO_CAT_CUOTAS`) SHALL ser independiente del código de
filtro que usa la generación de cuotas periódicas pendientes para `GENERAR_CUOTAS_PER_GRAL`, de forma
que uno no afecte al otro.

#### Scenario: Generación de cuotas y filtro del reporte conviven
- **WHEN** hay categorías seleccionadas y se dispara tanto `GENERAR_CUOTAS_PER_GRAL` como el reporte
- **THEN** cada uno usa su propio código de `TABLA_TEMPORAL_FILTRO`, y el borrado que hace
  `GENERAR_CUOTAS_PER_GRAL` de su propio código al terminar no vacía el filtro que usa el reporte

### Requirement: Compatibilidad con otros consumidores de los procedures modificados
`PROC_LIST_PADRON_COBRANZA` y `PROC_PADRON_COB_RESUMEN` SHALL mantener su comportamiento actual para
cualquier llamador que no envíe `FILTRO_CAT_CUOTAS` (parámetro nullable, sin filtrar por categoría
cuando es `NULL`).

#### Scenario: Otro reporte que no pasa el nuevo parámetro
- **WHEN** el reporte "padronCompletoAfiliados" llama a `PROC_LIST_PADRON_COBRANZA` o
  `PROC_PADRON_COB_RESUMEN` sin enviar `FILTRO_CAT_CUOTAS`
- **THEN** el resultado es idéntico al que devolvían antes de este change

# listado-deuda-zona Specification

## Purpose

Permite emitir el reporte de deuda por zona y por afiliado para un rango de fechas ingresado por
el usuario, sin cálculo de punitorio, garantizando primero que las cuotas periódicas de las
categorías elegidas estén generadas.

## Requirements

### Requirement: Emisión del reporte de deuda por zona
El sistema SHALL permitir emitir el reporte `listadoDeudaPorZonaDetallado.mrt` para el rango de
fechas cargado en `fecha_desde`/`fecha_hasta`, sin filtrar por categoría de cuota periódica ni por
entidad convenio, y sin calcular punitorio. La emisión solo ocurre después de que la generación de
cuotas periódicas pendientes (ver capability `generacion-cuotas-periodicas-pendientes`) concluyó con
éxito.

#### Scenario: Impresión con rango de fechas válido
- **WHEN** el usuario carga una fecha en `fecha_desde` y otra en `fecha_hasta`, opcionalmente
  selecciona categorías en `GRILLA_CATEGORIAS`, y hace click en `BTN_IMPRIMIR`
- **THEN**, una vez que la generación de cuotas periódicas pendientes concluye con éxito, el sistema
  ejecuta el reporte `listadoDeudaPorZonaDetallado.mrt`, alimentado por `PROC_LIST_PADRON_COBRANZA`
  (detalle por afiliado) y `PROC_PADRON_COB_RESUMEN` (resumen por zona), pasándoles `FECHA_DESDE` y
  `FECHA_HASTA` con los valores cargados, `FECHA_PUNITORIO` en `NULL`, y
  `COD_CAT_CUOTA_PERIODICA`/`COD_ENTIDAD_CONVENIO` en `NULL`, abriéndolo en una pestaña nueva del
  navegador (`ReporteJKMT.stimulsoft(..., modal=false)`)

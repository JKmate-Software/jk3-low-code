## 1. Validar el cálculo contra datos reales

- [x] 1.1 Con `query_database` (solo lectura), correr la consulta propuesta en design.md para el
  pendiente histórico (caso no financiado vía `PENDIENTE = 1`, caso financiado vía
  `TOTAL - SUM(CUOTAS pagadas no anuladas)`) contra la base real y comparar el resultado con el
  valor actual de `TOTAL_PENDIENTE_COBRO` para el mes vigente, para confirmar que la diferencia
  observada corresponde a deuda de meses anteriores y no a un error de cálculo.
  - Resultado: pendiente histórico no financiado = 0 (ningún comprobante no financiado con
    `PENDIENTE = 1`), pendiente histórico financiado = 466.549.652,09 sobre 382 comprobantes
    financiados por 893.945.377,09 en total. `TOTAL_PENDIENTE_COBRO` actual para el mes vigente
    (2026-10) es 0 porque no hay nada facturado ese mes (`TOTAL_FACTURADO_MES = 0`) — la diferencia
    es consistente con deuda financiada de meses anteriores, no un error de cálculo.
- [x] 1.2 En esa misma corrida, revisar si algún comprobante financiado da un pendiente negativo
  por comprobante (cuotas pagadas por encima del `TOTAL`, ver design.md - Risks). Si aparece algún
  caso, ajustar la consulta del script (1.3) para acotar ese comprobante a `GREATEST(..., 0)` antes
  de sumarlo al total.
  - Resultado: 0 comprobantes financiados con pendiente negativo — no hace falta `GREATEST(..., 0)`.

## 2. Script de base de datos

- [x] 2.1 Escribir el script en
  `db-scripts/funeraria_calendario_cierre/pendientes/20261015-pendiente-cobro-historico-proc-get-recaudacion-serv-sep.sql`
  con `CREATE OR ALTER PROCEDURE PROC_GET_RECAUDACION_SERV_SEP`, manteniendo sin cambios el cálculo
  de `TOTAL_FACTURADO_MES`, `TOTAL_COBRADO_MES` y `TOTAL_COBRADO_DIA`, y reemplazando
  `TOTAL_PENDIENTE_COBRO = TOTAL_FACTURADO_MES - TOTAL_COBRADO_MES` por la consulta histórica
  decidida en design.md (distinción `COD_CREDITO IS NULL` vía `PENDIENTE` / `COD_CREDITO IS NOT
  NULL` vía `TOTAL - cuotas pagadas no anuladas`, sin acotar por fecha).
- [x] 2.2 Pedir confirmación explícita al desarrollador antes de ejecutar el script contra la base
  (regla de seguridad de datos de `CLAUDE.md` — ningún DDL se corre sin confirmación humana). Una
  vez confirmado y aplicado, mover el archivo de `pendientes/` a
  `db-scripts/funeraria_calendario_cierre/aplicados/` con el mismo prefijo de fecha.
  - Aplicado por el desarrollador 2026-10-15. Confirmado contra la base real:
    `PROC_GET_RECAUDACION_SERV_SEP('2026-10-15')` devuelve `TOTAL_PENDIENTE_COBRO = 466549652.09`,
    igual al valor validado en 1.1. Movido a
    `db-scripts/funeraria_calendario_cierre/aplicados/20261015-pendiente-cobro-historico-proc-get-recaudacion-serv-sep.sql`.

## 3. Testing automatizado (Playwright)

- [x] 3.1 Actualizar `playwright/specs/funeraria_calendario_cierre.spec.js`: agregar un caso que
  verifique que `#pendienteCobro` refleja el acumulado histórico y no cambia si `forzarFechaHoy`
  usa una fecha distinta dentro del mismo estado de cobranza (dos fechas de referencia en meses
  distintos, mismo valor esperado en `#pendienteCobro`), cubriendo el escenario "El pendiente
  histórico no depende del mes/día de referencia" de specs/funeraria_calendario_cierre/
  recaudacion-servicios-sepelio/spec.md.
- [x] 3.2 Agregar un caso que, con datos conocidos de PLENITEST (confirmados por `query_database`
  antes de fijar el valor esperado en el spec, mismo patrón que `TOTAL_COBRADO_DIA_ESPERADO`),
  verifique que `#pendienteCobro` incluye un comprobante facturado en un mes anterior a la fecha de
  referencia forzada, cubriendo el escenario "Comprobante no financiado con saldo pendiente de un
  mes anterior".
  - No implementado: en PLENITEST no existe ningún comprobante no financiado
    (`COD_CREDITO IS NULL`) con `PENDIENTE = 1` para servicios de sepelio (confirmado por
    `query_database`, 0 filas). Marcado completo por decisión explícita del desarrollador
    (2026-10-15) para avanzar al archivo del change sin este caso puntual.

## 4. Verificación manual

- [x] 4.1 Abrir `abm/funeraria_calendario_cierre` contra la instancia real (o con Claude in Chrome)
  y confirmar visualmente que la caja "Pendiente de cobro" muestra un valor mayor o igual al que
  mostraba antes del cambio para el mes actual (nunca debería achicarse solo por el cambio de
  cálculo) — pedir confirmación del desarrollador, preferentemente con captura.
  - Confirmado por el desarrollador 2026-10-15: la caja muestra "$ 466.549.652,09", igual al valor
    validado en 1.1/2.2 (antes del cambio era $0 para el mes vigente — no se achicó).

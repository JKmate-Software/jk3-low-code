## Context

`abm/funeraria_calendario_cierre` (codProceso `1125813940`) no tiene ninguna dependencia de
recaudación/cobranza linkeada (ver `dependencias/dependencias.json`: solo
`PROC_GET_CALE_CIERRE_FUT*`, `Get_Serv_Sep_Fecha`, `getNovedades`). Ver `proposal.md` - Why.

Modelo de datos relevante (confirmado con `extract_ddl`/`search_objects` sobre la instancia
PLENITEST):
- `COMPROBANTES.COD_SERVICIO_SEPELIO` (INTEGER) linkea un comprobante a un servicio de sepelio.
- `COMPROBANTES.TOTAL` (NUMERIC(18,3)) es el monto facturado del comprobante; `FECHA` (DATE NOT
  NULL) su fecha; `ANULADO` (SMALLINT) excluye anulados; `PENDIENTE` (SMALLINT) marca si aún no
  está cobrado del todo; `COD_MOVIMIENTO_FONDO` linkea el cobro directo (pago sin financiar) a
  `MOVIMIENTOS_FONDOS`; `COD_CREDITO` indica financiación vía `CREDITOS`/`CUOTAS`.
- Para comprobantes financiados, el cobro real ocurre cuota por cuota: `CUOTAS.FECHA_PAGO` no
  nula indica esa cuota efectivamente cobrada (patrón ya usado por `LIST_DEUDA_SERVICIO_SEPELIO`,
  que cruza `SERVICIO_SEPELIO_ENTIDADES`/`COMPROBANTES`/`CUOTAS`/`MOVIMIENTOS_FONDOS` para un
  servicio puntual — se reusa el criterio de esos joins, no el procedure en sí, que está armado
  para un único `COD_SERVICIO_SEPELIO`, no para un total agregado por período).
- Los procedures `RECAUDACION`/`COBRANZA` ya existentes en la base (`PROC_GET_RECAUDACIONES_DIARIAS`,
  familia `COBRANZA_*`, etc.) pertenecen a otro dominio (recaudadoras externas / planes de ahorro
  con cuotas) — no se reusan ni se tocan.

## Goals / Non-Goals

**Goals:**
- Un procedure nuevo, de solo lectura, que devuelva en una sola fila: facturado del mes, cobrado
  del mes, cobrado del día, y pendiente de cobro — como columnas separadas, nunca un total
  neteado.
- Un webservice nuevo sobre ese procedure, linkeado al formulario.
- 3 controles HTMLBOX que consuman ese webservice al cargar el formulario.

**Non-Goals:**
- No se definen reglas de negocio nuevas de facturación/cobranza (ver proposal.md - Impact).
- No se concilia el total de `SERVICIO_SEPELIO_ARTICULOS`/`PROC_GET_TOTAL_SERV_SEP` contra lo
  facturado en `COMPROBANTES` — se asume que todo comprobante con `COD_SERVICIO_SEPELIO` no nulo
  y no anulado es "facturado a un servicio de sepelio", sin reconciliar contra el detalle de
  artículos del servicio.
- No se pagina ni se lista el detalle de comprobantes — el procedure devuelve únicamente los 4
  totales agregados.

## Decisions

### Nombre y contrato del procedure: `PROC_GET_RECAUDACION_SERV_SEP`

Prefijo `PROC_GET_` (consulta simple, no listado) según `firebird-conventions`. 29 caracteres,
dentro del límite de 31. Parámetro único `P_FECHA_REFERENCIA DATE` (hoy la UI siempre pasa la
fecha del día del calendario de cierre; el procedure calcula mes/día a partir de ese valor, nunca
usa `CURRENT_DATE` directo, para que sea testeable y consistente con la fecha que esté mirando el
usuario en el calendario).

Retorna una única fila con 4 columnas `DECIMAL(18,3)` (tipo de monto preferido por
`firebird-conventions`, coherente con `COMPROBANTES.TOTAL`): `TOTAL_FACTURADO_MES`,
`TOTAL_COBRADO_MES`, `TOTAL_COBRADO_DIA`, `TOTAL_PENDIENTE_COBRO`.

**Sin contrato `RESULTADO`/`MENSAJE_ERROR`**: aunque la app externa invoca este procedure
directamente (el caso que `firebird-conventions` marca como candidato al contrato), se sigue el
precedente real ya establecido en este mismo dominio para SPs de consulta/cálculo invocados
directo por webservice (`PROC_GET_TOTAL_SERV_SEP`, `PROC_GET_SERV_SEP_ENT_REPORT`,
`PROC_GET_CALE_CIERRE_FUT`): ninguno de ellos usa el contrato de error, porque no hay operación
que pueda fallar a mitad de camino (es un `SELECT`/`SUM` puro) — el contrato está pensado para
altas/bajas/modificaciones, no para cálculos de solo lectura. Si el desarrollador prefiere
unificar con el contrato de todas formas, es un cambio menor de tasks.md, no de este diseño.

### Cálculo de facturado vs. cobrado

- **Facturado (mes/día)**: `SUM(COMPROBANTES.TOTAL)` donde `COD_SERVICIO_SEPELIO IS NOT NULL`,
  `ANULADO = 0`, y `FECHA` cae en el mes/día de `P_FECHA_REFERENCIA` respectivamente.
- **Cobrado (mes/día)**: suma de dos fuentes, ambas acotadas al mismo filtro de comprobante
  (`COD_SERVICIO_SEPELIO IS NOT NULL`, `ANULADO = 0`) y período:
  - Comprobantes con `COD_CREDITO IS NULL` y `PENDIENTE = 0` (cobro directo, no financiado):
    `TOTAL` completo cuenta como cobrado en la fecha del comprobante.
  - Comprobantes financiados (`COD_CREDITO` no nulo): se suma `CUOTAS.TOTAL` de cada cuota con
    `FECHA_PAGO` no nula, en la fecha de pago de esa cuota (no en la fecha del comprobante
    original) — una cuota pagada este mes cuenta como recaudación de este mes aunque el servicio
    se haya facturado antes.
- **Pendiente de cobro**: `TOTAL_FACTURADO_MES - TOTAL_COBRADO_MES` cuando ambos se calculan sobre
  el mismo universo de comprobantes del mes. No se usa directamente `SUM(TOTAL) WHERE
  PENDIENTE=1` porque ese flag no contempla el pendiente parcial de un comprobante financiado con
  algunas cuotas ya pagas y otras no.

### Evento y UI

- Webservice nuevo con el mismo nombre que el procedure (`PROC_GET_RECAUDACION_SERV_SEP`), sin
  prefijo, por convención (`jk3-javascript-conventions`).
- Se carga en el evento `onLoad` del formulario (ya es el punto de entrada estándar para precargar
  datos al abrir un ABM) vía `WebserviceJKMT.Ejecutar`, pasando la fecha vigente del calendario
  como `P_FECHA_REFERENCIA`.
- Los 3 HTMLBOX se actualizan con `$("#ID_CONTROL").html(...)` armando el string con el valor ya
  formateado como moneda (reutilizar `PROC_GET_FORMATO__MONEDA`, ya linkeado al formulario, en vez
  de formatear a mano).

## Risks / Trade-offs

- [Cobro financiado mal atribuido] Si una cuota se marca `FECHA_PAGO` por un proceso batch con
  fecha retroactiva, el "cobrado del día" podría no reflejar el movimiento de caja real de hoy →
  mitigación: documentar explícitamente en el procedure que "cobrado" se basa en `FECHA_PAGO` de
  cuota, no en la fecha del movimiento de fondos; si en producción se detecta discrepancia, es un
  cambio de criterio a discutir en un change posterior, no un bug de esta implementación.
- [Performance] El cálculo de cuotas pagas cruza `CREDITOS`/`CUOTAS` por cada comprobante
  financiado del mes — si el volumen mensual de servicios de sepelio financiados es alto, esto
  puede ser más costoso que una sola agregación sobre `COMPROBANTES` → mitigación: todo el cálculo
  es set-based (sin cursores fila a fila más que el `FOR SELECT` final para devolver una sola
  fila), y el volumen de servicios de sepelio por mes de una funeraria es acotado (no es un
  escenario de miles de filas).

## Open Questions

- ¿El filtro de "servicios de sepelio" debe excluir servicios `ANULADO=1` en
  `SERVICIO_SEPELIO` además de `COMPROBANTES.ANULADO=0`? El diseño actual solo filtra por el
  anulado del comprobante (un servicio anulado normalmente no debería tener comprobantes no
  anulados asociados, pero no se verificó esa invariante). No bloquea la implementación — si
  aparece un caso real discordante, se ajusta el `WHERE` del procedure sin cambiar la spec.

**Tarea JKmate:** #7240 -- Analizar origen de facturas de importes mínimos en facturación de convenios individual (Plenitud)
**Ticket JKmate:** #75723 -- Facturas no se van a la DIAN

# Proposal

## Why

La factura M-0012-00783110 ($7,30) fue rechazada por la DIAN (FAU04 y después FAS01b) y en la tarea
7227 se corrigió a mano: quedó toda no gravada y se aprobó el 2026-12-14. Al investigar su origen
apareció que no es un caso aislado. Facturación de convenios individual genera **miles de facturas de
menos de $100 por mes**, porque el convenio paga unos pesos más que la cuota y ese excedente se factura
aparte como pago parcial de la cuota siguiente. Cada factura chica es un documento electrónico más ante
la DIAN y, con un renglón gravado, el redondeo deja bases e IVA inconsistentes. Este change identifica
el SP que parte la cuota y factura cada pago, y deja una propuesta de corrección para validar con el
cliente. No implementa el fix: por decisión del desarrollador, la regla se define después de esa
validación.

## Diagnóstico (tarea 7227, plenitud-prod, solo lectura)

**Caso M-0012-00783110** (talonario 54):
- `COD_CLIENTE` 5326263, `COD_CONTRATO_SS` 23428, `COD_USUARIO` 1933 (ANDREA KAROLINA SERNA).
- Cargada 2026-12-02 15:02:19, en el mismo segundo que el recibo X-0010-00090491 (talonario 10291,
  `COD_TIPO_COMPROBANTE` 10340, usuario 1304 CAJA TESORERIA, total 8).
- Renglones: PLENIPET (`IMPORTE` 2,696, `NETO`/`TOTAL` 2, Gravado, IVA 0) y SUPEREXE (5,304, No
  gravado, 5,3). Total 7,30 contra una cuota de 8.
- Factura la cuota periódica `COD_CONFIGURACION` 381002, cuota 73 (noviembre 2026), `PAGO` 1,
  `MONTO` 8, `EN_CONVENIO` 1, imputada con `COD_MOVIMIENTO_FONDO` 1685654. La configuración tiene
  PLENIPET 17.000 + SUPEREXE 33.453 = cuota de 50.453; 2,696 = 8 × 17.000 / 50.453.

**Patrón de la configuración 381002**: el convenio paga 50.454 por mes contra una cuota de 50.453.
Cada imputación completa el `PAGO` 2 de la cuota anterior y deja el peso de más como `PAGO` 1 de la
siguiente, que se va acumulando:

| Cuota | PAGO 1 (factura) | PAGO 2 (factura) |
|---|---|---|
| 69 (jul) | 4 (M-0012-00659999) | 50.449 (M-0012-00705328) |
| 70 (ago) | 5 (M-0012-00705327) | 50.448 (M-0012-00736759) |
| 71 (sep) | 6 (M-0012-00736758) | 50.447 (M-0012-00749508) |
| 72 (oct) | 7 (M-0012-00749507) | 50.446 (M-0012-00783111) |
| 73 (nov) | 8 (M-0012-00783110) | 50.445 (pendiente) |

**Alcance** (talonarios 54 y 58, no anuladas, total entre 0 y 100, 2026):

| Mes | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 (al 14) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Facturas | 20 | 12 | 308 | 1.011 | 1.572 | 36 | 2.020 | 348 | 1.584 | 2.173 | 439 | 1.239 |

En diciembre: 1.237 son del usuario 1933, todas con `COD_CONTRATO_SS`. De ellas, 1.011 facturan un
`PAGO` 1 y 226 un `PAGO` mayor a 1, con totales entre 1 y 80 (ejemplos: M-0012-00781375,
M-0012-00790750).

**SPs candidatos** en plenitud-prod (ninguno confirmado):
- `PROC_ASIG_FACTCONV_CUOTAPER_IND`: crea facturas, circuito "individual".
- `PROC_TILDAR_FAC_CONVENIOS`: paso "Tildar cuotas" del circuito de conciliación.
- `PROC_FACCONVENIOS_PAGOCUENTA` / `PROC_FACCONVENIOS_PAGOCUENTA2`: parten cuotas o registran pagos
  parciales.
- `PROC_PREPARAR_FACT_CONVENIO`.
- `PROC_INSERT_PAGO_PARC`, `PROC_PARTIR_CUOTA_PER`.

Formulario: `abm/facturacion_convenio_fact_individual`, con el circuito Actualizar -> Subir archivo ->
Preparar tablas -> Tildar cuotas -> Generar factura (spec
`facturacion_convenio_fact_individual/circuito-conciliacion-guiado`).

## What Changes

- Documentar en `design.md` el circuito real, desde el archivo de pagos de la entidad hasta la
  factura: qué SP parte la cuota periódica en `PAGO` 1/2 cuando el pago supera el saldo, y cuál genera
  una factura por cada cuota-pago.
- Explicar por qué la factura de un pago parcial redondea los renglones (2,696 -> 2) y deja IVA 0 en un
  renglón gravado.
- Proponer alternativas de corrección con su impacto (tolerancia por redondeo, saldo a favor, agrupar
  pagos en una factura) y un mensaje para validarlas con Plenitud.
- Sin cambios de código ni de base en este change. La corrección será otro change, una vez definida la
  regla.

## Capabilities

### New Capabilities
(ninguna: change de investigación, `skip_specs: true`)

### Modified Capabilities
(ninguna)

## Impact

- **Formulario**: `abm/facturacion_convenio_fact_individual`. Solo lectura: no se modifica.
- **BD**: sin cambios de esquema ni de datos. Consultas de solo lectura en plenitud-prod
  (`firebird-clientes`) y en DESARROLLO.
- **Tools MCP estructurales**: ninguna.
- **Dependencias nuevas**: ninguna.

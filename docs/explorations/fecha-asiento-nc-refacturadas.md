# Fecha del asiento en las NC refacturadas (#6957 y #6979)

**Change:** `apt-fecha-asiento-nc-refacturadas` · **Ticket:** #72215 · **Base:** tepic-prod · **Aplicado:** 2026-12-03

## Qué se hizo

Las NC de reemplazo de #6957 (NC con importe doble, `TEPIC_NCDOBLES_REHACER`) y de #6979 (NC por descuento
sin prorrateo, `TEPIC_NCDESC_REHACER`) estaban fechadas el 25/11/2026 y el 26/11/2026. Ahora
`COMPROBANTES.FECHA` y `COMPROBANTES.FECHA_CONTABLE` son iguales a `ASIENTOS.FECHA` de su asiento contable.

- **CFDI:** no se tocó. El XML timbrado conserva la fecha de emisión real (25 y 26/11/2026), porque el SAT no
  timbra un CFDI con fecha atrasada. La diferencia entre la fecha del sistema y la del CFDI la aceptó el
  desarrollador.
- **Respaldo y rollback:** `TMP_FNC_FECHA_BKP` guarda la fecha anterior de cada NC. Paso 99 de
  `db-scripts/TEPIC_NC_FECHA_ASIENTO/otras-bases/tepic-prod-01-fecha-asiento-nc-refacturadas.sql`.

## R1: NC que salieron de noviembre, por mes destino (2026)

| Mes | #6957 NC | #6957 total | #6957 IVA | #6979 NC | #6979 total | #6979 IVA |
|---|---|---|---|---|---|---|
| 01 | 141 | 53.438,94 | 7.308,60 | 226 | 75.385,83 | 10.112,82 |
| 02 | 313 | 145.358,98 | 19.595,84 | 30 | 47.236,59 | 6.496,86 |
| 03 | 323 | 57.347,23 | 7.345,06 | 79 | 140.756,24 | 18.495,66 |
| 04 | 267 | 115.189,59 | 15.508,62 | 79 | 39.129,27 | 5.378,25 |
| 05 | 248 | 88.590,58 | 11.849,61 | 110 | 59.901,08 | 8.237,14 |
| 06 | 220 | 79.482,61 | 10.599,96 | 154 | 58.717,61 | 8.080,19 |
| 07 | 234 | 63.701,46 | 5.728,75 | 172 | 61.249,95 | 8.432,99 |
| 08 | 41 | 8.393,76 | 1.153,43 | 226 | 35.011,42 | 4.798,83 |
| 09 | — | — | — | 275 | 72.168,49 | 9.853,98 |
| 10 | — | — | — | 308 | 52.950,82 | 7.215,35 |
| 11 | — | — | — | 123 | 20.955,55 | 2.856,15 |
| **Total** | **1.787** | **611.503,15** | **79.089,87** | **1.782** | **663.462,85** | **89.958,22** |

- `FECHA_CONTABLE` cambió en 331 NC de #6957 y en 2 de #6979. En las demás ya coincidía con el asiento.
- Las 123 NC de #6979 con destino noviembre siguen en noviembre, con la fecha de su asiento (hasta el 12/11).
- **A revisar por la contadora:** los reportes que filtran por `COMPROBANTES.FECHA` (libro de ventas, ISR,
  DIOT) mueven estas NC de noviembre a su mes de origen. Si alguno de esos períodos ya se declaró, ella
  evalúa la diferencia.

## Controles (2026-12-03)

| Control | Resultado |
|---|---|
| C1: universo y aplicadas | T6957 1.787 / 1.787; T6979 1.782 / 1.782 |
| C2: `FECHA` ≠ asiento / `FECHA_CONTABLE` ≠ asiento | 0 / 0 |
| C2: asiento de módulo con otra fecha | 0 |
| C3: timbradas / anuladas | 3.569 / 0 |

Casos testigo:

| NC | Origen | Fecha anterior | Fecha nueva |
|---|---|---|---|
| N-0000-00001190 (talonario 10279) | #6957 | 25/11/2026 | 03/02/2026 |
| N-0001-00006775 (talonario 10280), reemplazo de N-0001-00006499 | #6979 | 26/11/2026 | 11/11/2026 |

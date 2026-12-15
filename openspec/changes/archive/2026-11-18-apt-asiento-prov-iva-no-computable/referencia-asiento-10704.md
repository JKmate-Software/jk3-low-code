# Referencia para task 3.3 (antes de aplicar los scripts)

Capturado en DESARROLLO el 2026-11-17, con `GENERAR_ASIENTO_PROV` en su versión previa al change.

- Asiento `COD_ASIENTO` 431085, `COD_COMPROBANTE_PROVEEDOR` 22838, tipo 10704 ("Factura Comprobacion"),
  modelo 71, fecha 2026-11-13.
- Los artículos del comprobante tienen 4 reglas condicionales de IVA en `ARTICULOS_REGLAS_CONDICIONALES`
  (`ES_IVA = 1`).

`DET_ASIENTOS_MODULOS`:

| ITEM | COD_CUENTA | DEBE | HABER | LEYENDA |
|---|---|---|---|---|
| 1 | 5080 | 774,14 | 0 | CH-42735 GTO X COM PREMIOS CONCURSO DE DIBUJO |
| 2 | 4258 | 123,86 | 0 | IVA 16% |
| 3 | 3964 | 0 | 898 | (nulo) |

`MACRO`, `ITEMDIST`, `COD_REGLA_CONDICIONAL` y `COD_REGLA_CONDICIONAL_CC` nulos en los tres renglones.

## Asiento para 3.2 (antes de marcar el tipo)

Asiento 431088, comprobante 22854 (`0-0000-00007AFB`, tipo 10432, modelo 71, total 2.400), generado con la
versión previa del SP. Para 3.2 se marca temporalmente el tipo 10432 (decisión del desarrollador: el único
10731 con IVA y retención, el 6651, está contabilizado); en 3.5 se desmarca y se regenera.

| ITEM | COD_CUENTA | DEBE | HABER | LEYENDA |
|---|---|---|---|---|
| 1 | 5098 | 2.091,50 | 0 | ARREGLO DE FLORES PARA DONACION A MISA FIELES DIFUNTOS $1800 IVA INCLUIDO A PROV |
| 2 | 4261 | 334,64 | 0 | IVA 16% |
| 3 | 3990 | 0 | 26,14 | ISR RESICO GENERAL 1.25% |
| 4 | 3964 | 0 | 2.400 | (nulo) |

# apt-alocal-terreno-tipo-21 — contratos ALOCAL-0002 corregidos a tipo 21

Change: `openspec/changes/apt-alocal-terreno-tipo-21/`. Aplicado el 2026-12-01.

## Causa

En la carga inicial desde Intelisis, los artículos `LOCAL-*` se migraron como contrato tipo 21 (TERRENOS Y
NICHOS) con su fila en `CONTRATOS_PARCELAS`. Los de la familia `ALOCAL-*` quedaron como servicio: tipo 18 en
la venta original y tipo 19 en la cesión. `ALOCAL-0002` «CRIPTAS DE 4 GAVETAS TERRENO FOPSI» es el terreno,
así que esos contratos quedaron como terrenos sin parcela. Caso que lo hizo visible: contrato 99959
(propuesta 74176, cesión `CEN216`, parcela JAZMIN-A-15).

## Universo

Contratos con `ANULADO = 0`, tipo 18 o 19, artículo `ALOCAL-0002` en `MIG_VICSFCONTRATOD` (por
`COD_CONTRATO_JK`) y propuesta sobre una parcela en `PARCELA.COD_ESTADO = 44`. Entran todos los estados del
contrato, incluidos los cancelados.

| Base | Tipo 18 | Tipo 19 | Total | Foto |
|---|---|---|---|---|
| tepic-test | 220 | 6 | 226 | `apt-alocal-terreno-tipo-21-universo-test.csv` |
| tepic-prod | 220 | 6 | 226 | `apt-alocal-terreno-tipo-21-universo.csv` |

En las dos bases el universo era idéntico, fila por fila (verificado con checksums por columna). Ningún
contrato tenía fila en `CONTRATOS_PARCELAS`.

## Regla aplicada (design D3)

Por contrato, dentro de un único `EXECUTE BLOCK` (todo o nada, `tepic-prod-02-correccion.sql`):

- `CONTRATOS.COD_TIPO_CONTRATO` pasa a 21.
- Se inserta su fila en `CONTRATOS_PARCELAS` con la misma regla que tienen los tipo 21 bien migrados:

| Campo | Valor |
|---|---|
| `COD_CONTRATO_PARCELA` | `COD_CONTRATO` |
| `COD_PARCELA` | `PROPUESTA.COD_PARCELA` |
| `IMPORTE_PARCELA` | `MIG_VICSFCONTRATOD.VICSFPRECIOCTE_JK` |
| `CANTIDAD_CUOTAS` | `MIG_VICSFCONTRATOD.VICSFNUMPAGOS` |
| `COD_LISTA_PRECIO` | 1322 «MIGRACION» |
| `CANTIDAD_LUGARES_HABILITA` | 24 |

## Resultado

| Paso | tepic-test | tepic-prod |
|---|---|---|
| PRE-1 (`CON_CP`, `SIN_DATOS_MIG`) | 0, 0 | 0, 0 |
| PRE-2 (lista 1322) | existe | existe |
| 02: `N_UNIVERSO / N_UPD / N_INS` | 226 / 226 / 226 | 226 / 226 / 226 |
| POST-1 (universo restante) | 0 filas | 0 filas |
| POST-2 (`CONTRATOS`, resto de columnas) | 226, todo 0 | 226, todo 0 |
| POST-3: 99959 | tipo 21, JAZMIN-A-15, 15.088,96, 209 cuotas | ídem |
| POST-3: 99960 | tipo 19, sin parcela | ídem |

Las escrituras se hicieron por `firebird-clientes` con `change = apt-alocal-terreno-tipo-21`.

## Cómo revertir

`db-scripts/TEPIC_ALOCAL_TERRENO_T21/otras-bases/tepic-prod-04-rollback.sql`, ya completado con los
códigos de la foto de prod: R1 borra las 226 filas de `CONTRATOS_PARCELAS`, R2 devuelve 220 contratos a
tipo 18 y R3 devuelve 6 a tipo 19. Se corre con ok explícito, una sentencia por vez y con el parámetro
`change`. Después, PRE-1 de `tepic-prod-01-universo.sql` tiene que volver a dar 220 + 6. Las mismas
listas sirven para tepic-test (universo idéntico).

## Aviso a contabilidad

2026-12-01: el desarrollador avisó a contabilidad que los 226 contratos pasan de servicio (18/19) a terreno
(21) y que cambia su clasificación en `PROC_COBROS_ACT` y en el cruce ISR. Contabilidad dio el ok. No se
regeneraron asientos ni comprobantes.

## Fuera de alcance

- Las 60 propuestas sobre parcelas en estado 44 que solo tienen contrato de construcción (`ALOCAL-0001`),
  sin contrato de terreno.
- Los contratos `ALOCAL-0002` sobre parcelas en otros estados.
- El estado 44 (VENDIDA A VERIFICAR MIG) de las parcelas: no se cambió.

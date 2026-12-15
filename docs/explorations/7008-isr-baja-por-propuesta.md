# Tarea 7008 — ISR: contratos vigentes que salen dados de baja por la cancelación de otro contrato de la propuesta

**Tarea JKmate:** #7008 | **Ticket JKmate:** #72215 | **Base:** tepic-prod (`firebird-clientes`) | **Fecha:** 2026-11-27

## Síntoma

En `PROC_CONSULTA_ISR_TEPIC`, cuando una propuesta migrada de Intelisis tiene un contrato cancelado,
todos sus contratos salen con `FECHA_BAJA` / `FECHACANCELACION`, aunque los demás sigan vigentes.

Caso de la tarea, propuesta 98128 (contratos del 31/01/2022):

| Contrato | Artículo | Estado JK | Cancelación en MIG_VENTA | Hoy en el ISR |
|---|---|---|---|---|
| 119846 | LOCAL-0061 | VIGENTE | — | baja 11/04/2022 (mal) |
| 119847 | SERV-0018 | VIGENTE | — | baja 11/04/2022 (mal) |
| 119848 | ATAU-4200 | CANCELADO | 718251 "Cancela Contrato SS", ATAU-4200, CONCLUIDO, 11/04/2022 | baja 11/04/2022 (bien) |

## Causa raíz (confirmada)

SP vigente: `db-scripts/PROC_CONSULTA_ISR_TEPIC/aplicados/20261125-apt-tarea-6951-isr-sin-contado-2026.sql`,
líneas 186-191, bloque `IF (:FECHA < '01/01/2026')`:

```sql
SELECT FIRST 1 CAST(MV.FECHAEMISION AS DATE)
FROM MIG_CONTRATO MC
INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID AND MV.MOV IN ('Cancelacion Contrato', 'Cancela Contrato SS')
WHERE MC.COD_PROPUESTA = :COD_PROPUESTA
INTO :FECHA_BAJA;
FECHACANCELACION = :FECHA_BAJA;
```

Tres defectos en esa búsqueda:

1. **Busca por propuesta, sin el artículo del contrato.** `MIG_CONTRATO` es la cabecera de la
   propuesta (un registro por propuesta), así que la cancelación de un contrato se copia a todos los
   contratos de esa propuesta.
2. **No filtra `MV.ESTATUS = 'CONCLUIDO'`.** También toma cancelaciones anuladas en Intelisis
   (`ESTATUS = 'CANCELADO'`). Ejemplos de vigentes afectados: 52496, 67394, 77772, 82019, 89600,
   93185.
3. **`FIRST 1` sin `ORDER BY`.** Si la propuesta tiene varias cancelaciones, toma una cualquiera.

### Qué no está afectado (hipótesis descartadas)

- **Importes de cancelación y devolución** (`IMPORTECANCELACION*`, `DEVOLUCIONCONTRATO*`, líneas
  204-244): ya filtran por `ESTATUS = 'CONCLUIDO'` y por artículo exacto. Como respaldo usan el
  prefijo de 5 caracteres, solo si ningún otro contrato de la propuesta tiene ese artículo exacto.
- **Estatus de otorgamiento** (cambio o, líneas 626-643): lee `CONTRATOS.FECHA_BAJA` y el estado del
  contrato, no la variable `FECHA_BAJA` que se pisa en el bloque migrado.
- Ventas desde 01/01/2026: no pasan por ese bloque.

Columnas de salida afectadas: solo `FECHA_BAJA` y `FECHACANCELACION`.

## Cómo relacionar la cancelación de MIG_VENTA con el contrato

Con la misma regla que ya usan los importes:

1. `MV.ESTATUS = 'CONCLUIDO'`;
2. `MV.VVICSFCONTRATODARTICULO` igual al artículo del contrato (`DET_COMPROBANTES.COD_ARTICULO` de su
   comprobante);
3. si no hay coincidencia exacta: mismo prefijo de 5 caracteres, siempre que ningún otro contrato de
   la propuesta tenga ese artículo exacto.

El prefijo solo no sirve: `LEFT(art, 5)` es `ATAU-` / `SERV-`, así que ATAU-4200 (cancelado)
"coincide" con ATAU-5000 (vigente). Pasa en las propuestas 7146, 14852 y 61120, entre otras.

Si hay varias cancelaciones del mismo artículo (parciales), se toma la **última** (`MAX`), por decisión
del desarrollador (2026-11-27). Pasa en los contratos 103699 y 110470.

Si no hay ninguna coincidencia, queda la `FECHA_BAJA` de `CONTRATOS`, que es lo que hace hoy el SP
cuando el `SELECT` no devuelve filas.

## Alcance

Universo: contratos anteriores a 2026 en propuestas con alguna cancelación en MIG_VENTA. No aplica los
demás filtros del ISR (tipo 1013/1016, contado), así que el número que sale en el reporte es igual o
menor.

| | Hoy | Con la regla propuesta |
|---|---|---|
| Vigentes que salen con fecha de baja | ~255 | **3** |
| Cancelados que toman su fecha de MIG_VENTA | 11.361 | 11.347 |
| Cancelados sin fecha en MIG_VENTA (usan `CONTRATOS.FECHA_BAJA`) | 13 | 27 |

**252 contratos vigentes de 213 propuestas** dejan de salir dados de baja.

Consulta de alcance (clasifica cada contrato con la regla propuesta):

```sql
WITH CANC AS (
  SELECT MC.COD_PROPUESTA, MV.VVICSFCONTRATODARTICULO ART
  FROM MIG_CONTRATO MC
  INNER JOIN MIG_VENTA MV ON MV.CONTRATOID = MC.ID
    AND MV.MOV IN ('Cancelacion Contrato', 'Cancela Contrato SS') AND MV.ESTATUS = 'CONCLUIDO'
),
CT AS (
  SELECT C.COD_PROPUESTA, C.COD_CONTRATO, C.COD_ESTADO_CONTRATO, D.COD_ARTICULO ART
  FROM CONTRATOS C
  LEFT JOIN DET_COMPROBANTES D ON D.COD_TALONARIO = C.COD_TALONARIO AND D.NRO_COMPROBANTE = C.NRO_COMPROBANTE
  WHERE C.FECHA < '01/01/2026'
    AND C.COD_PROPUESTA IN (SELECT M2.COD_PROPUESTA FROM MIG_CONTRATO M2
        INNER JOIN MIG_VENTA V2 ON V2.CONTRATOID = M2.ID AND V2.MOV IN ('Cancelacion Contrato', 'Cancela Contrato SS'))
),
CL AS (
  SELECT CT.*,
    CASE WHEN EXISTS (SELECT 1 FROM CANC X WHERE X.COD_PROPUESTA = CT.COD_PROPUESTA AND X.ART = CT.ART) THEN 'exacto'
         WHEN EXISTS (SELECT 1 FROM CANC X WHERE X.COD_PROPUESTA = CT.COD_PROPUESTA AND LEFT(X.ART, 5) = LEFT(CT.ART, 5)
              AND NOT EXISTS (SELECT 1 FROM CONTRATOS C2
                  INNER JOIN DET_COMPROBANTES D2 ON D2.COD_TALONARIO = C2.COD_TALONARIO AND D2.NRO_COMPROBANTE = C2.NRO_COMPROBANTE
                  WHERE C2.COD_PROPUESTA = CT.COD_PROPUESTA AND C2.COD_CONTRATO <> CT.COD_CONTRATO AND D2.COD_ARTICULO = X.ART)) THEN 'left5 sin dueno'
         ELSE 'sin fecha MIG' END AS CLASE
  FROM CT
)
SELECT CL.CLASE, E.ESTADO, COUNT(*) CONTRATOS, COUNT(DISTINCT CL.COD_PROPUESTA) PROPUESTAS
FROM CL
LEFT JOIN ESTADOS_CONTRATOS E ON E.COD_ESTADO_CONTRATO = CL.COD_ESTADO_CONTRATO
GROUP BY CL.CLASE, E.ESTADO
ORDER BY 1, 2
```

Los contratos afectados hoy son los `VIGENTE` / `CONCLUIDO` de la clase `sin fecha MIG`.

## Inconsistencias de datos para IT

Tres contratos vigentes en JakeMate tienen una cancelación CONCLUIDA del mismo artículo en Intelisis.
Hay que confirmar con IT de TEPIC cuál de los dos sistemas tiene el estado correcto:

| Propuesta | Contrato | Artículo | Cancelación Intelisis | `CONTRATOS.FECHA_BAJA` |
|---|---|---|---|---|
| 51551 | 91575 | ATAU-4100 | 08/12/2017 | 1900-01-01 |
| 85896 | 107103 | SERV-0008 | 21/11/2019 | NULL |
| 117145 | 133820 | SERV-0030 | 30/12/2024 | NULL |

## Contratos con `FECHA_BAJA` = 1900-01-01

En `CONTRATOS` hay **459** contratos con `FECHA_BAJA` = 1900-01-01, todos con alta anterior a 2026 y
`FECHA_HORA_BAJA` nula: **457 cancelados** y **2 vigentes** (uno es el 91575). Es un valor por
defecto de la migración. En Intelisis, la cabecera de esas propuestas (`MIG_CONTRATO`) dice VIGENTE
y no tiene `FECHACANCELACION`.

| Grupo (cancelados) | Contratos | Fecha que corresponde |
|---|---|---|
| Con cancelación CONCLUIDA en Intelisis (regla de arriba) | 205 | Fecha de Intelisis (MAX), entre el 24/08/2016 y el 24/11/2025 |
| Sin ningún dato de baja en Intelisis | 252 | 31/07/2016, por decisión del desarrollador (2026-11-27) |

- Los 252 sin dato son altas entre 31/12/1988 y 16/05/2016: ninguno queda con la baja antes del alta.
  Las cancelaciones de Intelisis arrancan en agosto de 2016, así que son bajas anteriores al
  sistema.
- Ninguna de las 205 fechas de Intelisis es anterior al alta del contrato.
- Los 457 cancelados tienen hoy `COD_MOTIVO_BAJA` nulo. La corrección les pone 4 ("Cancelación
  automática"), a pedido del desarrollador.
- Los 2 vigentes quedan fuera de la corrección y se reportan con las inconsistencias.
- `CONTRATOS` no tiene triggers de update: solo `CRE_CONTRATOS`, `TR_CONTRATOS_INS` y
  `TR_CONTRATOS_2`, los tres before insert.
- En el ISR, el cambio de 1900 a una fecha real no modifica el estatus de otorgamiento (regla
  "cancelado con baja <= `FECHA_HASTA` = Otorgado"): todas las fechas son anteriores a 2026.

## Corrección

Va en el change `apt-tarea-7008-isr-fecha-baja-por-contrato`: el SP con la regla de arriba y la
corrección de los 457 cancelados.

## Resultado (2026-11-27, tepic-prod)

- **SP (cambio q):** aplicado y válido. El largo de la fuente (28.974) coincide con el script.
- **`CONTRATOS`:** 457 filas actualizadas.
  - 205 con la fecha de Intelisis (24/08/2016 a 24/11/2025) y 252 con el 31/07/2016; las 457 con
    `COD_MOTIVO_BAJA` = 4.
  - Ninguna queda con la baja antes del alta.
  - Testigos: 119848 en 11/04/2022, 103699 en 29/03/2022 y 110470 en 10/10/2023.
  - Siguen con 1900-01-01 solo los 2 vigentes.
- **ISR `('2025-12-31', '2024-12-31')`**, corrido por el desarrollador:
  - 21.367 filas;
  - saldo 147.982.798,96 y cancelación 97.745.860,65 / 6.201.420,02, iguales al control anterior;
  - por estado: 5.220 cancelados (5.219 con fecha de baja) y 15.956 vigentes, ninguno con fecha de
    baja. En ACTIVO, CONCLUIDO, OTORGADO y PARCIALMENTE OTORGADO tampoco hay fechas de baja.
  - Los 3 contratos para IT no aparecen con fecha de baja, así que no entran en el reporte al corte.

# Design

## Context

- Versión vigente del SP en tepic-prod: `db-scripts/PROC_CONSULTA_ISR_TEPIC/aplicados/20261125-apt-tarea-6951-isr-sin-contado-2026.sql`
  (cambio p). El largo del cuerpo, 27.299, coincide con `CHAR_LENGTH(RDB$PROCEDURE_SOURCE)` el
  2026-11-27.
- `MIG_CONTRATO` tiene una fila por propuesta (cabecera de Intelisis). La única forma de llevar una
  venta de `MIG_VENTA` a un contrato de JakeMate es el artículo: `MV.VVICSFCONTRATODARTICULO` contra
  `DET_COMPROBANTES.COD_ARTICULO` del comprobante del contrato. Es lo que ya hacen los importes de
  cancelación y devolución (cambio e) y el folio (cambio k/m).
- En el bloque migrado, el cursor ya trae `C.FECHA_BAJA` en `FECHA_BAJA` y en `FECHACANCELACION`. Hoy,
  si el `SELECT FIRST 1` no devuelve filas, esas variables quedan con ese valor.
- Las 457 filas de `CONTRATOS` con 1900-01-01 tienen `FECHA_HORA_BAJA` nula y ningún trigger de
  update. Diagnóstico y números en `docs/explorations/7008-isr-baja-por-propuesta.md`.

## Goals / Non-Goals

**Goals:**
- Que la fecha de baja del ISR en ventas migradas sea la del contrato y no la de la propuesta.
- Reemplazar el 1900-01-01 de los contratos cancelados por una fecha real (o el 31/07/2016 acordado).

**Non-Goals:**
- Cambiar el estado de un contrato. Los 3 vigentes que en Intelisis figuran cancelados (91575, 107103,
  133820) y los 2 vigentes con 1900-01-01 quedan como están, para que IT los revise.
- Tocar `FECHA_HORA_BAJA` u otras columnas de baja. `COD_MOTIVO_BAJA` sí se completa con 4
  ("Cancelación automática") en los 457 contratos corregidos, a pedido del desarrollador; hoy todos
  lo tienen nulo.
- Ventas desde 01/01/2026: ya usan los datos de JakeMate.

## Decisions

1. **Misma regla de correspondencia que los importes (cambio e).** Primero el artículo exacto; si no
   hay, el mismo prefijo de 5 caracteres, siempre que ningún otro contrato de la propuesta tenga ese
   artículo exacto. Las dos con `ESTATUS = 'CONCLUIDO'`.
   - Alternativa descartada: el prefijo solo. `ATAU-` / `SERV-` agrupa toda la familia, así que
     ATAU-4200 (cancelado) se pegaría a ATAU-5000 (vigente), como en las propuestas 7146 y 61120.
   - Alternativa descartada: `MIG_VICSFCONTRATOD.COD_CONTRATO_JK`, que liga directo con el contrato.
     Tiene el estatus por renglón pero no la fecha de baja, y en los casos con 1900-01-01 su
     `ESTATUS` dice "Otorgado" aunque el contrato esté cancelado.
2. **`MAX` de la fecha de emisión.** En las cancelaciones parciales (103699, 110470), la baja queda
   completa con la última. Decisión del desarrollador (2026-11-27). Además deja el resultado
   determinístico, porque reemplaza un `FIRST 1` sin `ORDER BY`.
3. **Mover la lectura del artículo antes de la fecha.** `ARTICULO_CONTRATO` hoy se lee después; se
   sube al principio del bloque migrado para usarlo en la fecha y en los importes. Se agrega una
   variable `BAJA_MIG DATE` porque `SELECT MAX(...) INTO` siempre devuelve una fila (con `NULL` si no
   hay datos): sin la variable se pisaría la `FECHA_BAJA` del cursor con `NULL`. Se asigna
   `FECHA_BAJA` = `FECHACANCELACION` = `BAJA_MIG` solo si no es nula.
4. **Corrección de datos con `MERGE`, no con `UPDATE` correlacionado.** El origen es una tabla derivada
   con `COD_CONTRATO` y la fecha nueva:
   - la fecha nueva es `COALESCE(fecha por artículo exacto, fecha por prefijo, DATE '2016-07-31')`;
   - el `ON` repite `FECHA_BAJA < '01/01/1901'`, así que el script es idempotente;
   - el universo son los contratos con estado `CANCELADO` (`ESTADOS_CONTRATOS`): quedan afuera los 2
     vigentes.
5. **31/07/2016 para los cancelados sin dato en Intelisis.** Decisión del desarrollador. Son altas
   hasta el 16/05/2016, y las cancelaciones de Intelisis empiezan el 24/08/2016: son bajas anteriores
   al sistema. Ningún contrato queda con la baja antes del alta.
6. **Orden de aplicación:** primero el SP y después los datos. Son independientes: el SP no lee
   `CONTRATOS.FECHA_BAJA` en el bloque migrado salvo como valor de respaldo, y el cambio o lo lee
   para el estatus.

## Risks / Trade-offs

- [Otro reporte filtra por `FECHA_BAJA` y contaba con 1900-01-01 como "sin fecha real"] → En
  `CONTRATOS` el 1900-01-01 aparece solo en estos 459 contratos. El cambio queda documentado en la
  tarea y en el ticket, y el rollback restaura el valor exacto.
- [Fecha de prefijo equivocada en un caso raro] → Es la misma regla que ya validaron los importes
  contra Intelisis. Solo 1 de los 457 contratos usa el prefijo.
- [Corridas pesadas del SP por MCP] → Las corridas completas del SP las hace el desarrollador en
  IBExpert o SQLHammer (memoria `consultas-pesadas-firebird`).
- [Cambio de datos de producción fuera de la excepción de tepic-prod] → Ok explícito del
  desarrollador sobre el script mostrado, rollback previo con la lista de `COD_CONTRATO`, y conteo
  esperado de filas (457) antes de confirmar.

## Migration Plan

1. Rollback del SP (copia de la versión vigente) y de los datos (lista de los 457 `COD_CONTRATO`
   con 1900-01-01).
2. El desarrollador corre una línea base del ISR `('2025-12-31', '2024-12-31')`: filas, sumas de
   importes y conteo de `FECHA_BAJA` por estado.
3. Aplicar el SP, y después el `MERGE`, cada uno con su ok.
4. Validación (tasks del grupo 4).

Rollback: `rollback/<fecha>-apt-tarea-7008-...-01-sp-rollback.sql` (el `CREATE OR ALTER` anterior) y
`rollback/<fecha>-apt-tarea-7008-...-02-contratos-fecha-baja-rollback.sql` (vuelve a 1900-01-01 y
motivo de baja nulo los 457 contratos).

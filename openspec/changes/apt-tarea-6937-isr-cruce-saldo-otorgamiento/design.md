# Design

## Context

Ver proposal.md, "Why". Estado de partida en tepic-prod:

- `TMP_ISR_V2_EXCEL`: 21.368 filas del Excel Depurado (`NRO_FILA` = fila del Excel, PK). Tiene
  contrato, `MOVID_EXCEL`, folio, artículo (`TIPO_CONTRATO`), fechas, estatus y precio/IVA/total. Está
  la fila 14926 (CEN6267, copia CXC, `EXCLUIR` = 1). Las 4 filas de $1 tienen `EXCLUIR` = 1, pero el
  cambio n ya las volvió emparejables.
- `TMP_ISR_V2_JK`: 21.363 filas (PK `COD_CONTRATO`), cargadas con el SP **antes** del cambio n. Tiene
  `ARTICULO`, `CFDI_ART` y `CFDI_SP_NUEVO` (folio del SP con el cambio m). Faltan los 4 contratos de
  contado de $1: 129644, 129819, 134083 y 137194.
- `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` devuelve 21.367 filas, con el cambio m y el
  cambio n aplicados.
- En el Excel, las columnas a comparar son la 20 (Saldo Total), la 23 ("Estatus del contrato": es el
  otorgamiento, no la 12 "Estatus") y de la 36 a la 39 (devolución y cancelación). En los importes,
  la celda vacía equivale a 0 (saldo vacío en 14.801 filas). No hay texto en esas columnas.
- `ESTADOS_OTORGAMIENTOS` en tepic-prod:
  - 1 CANCELADO (59 contratos)
  - 2 No Otorgado
  - 3 Otorgado
  - 4 Parcialmente Otorgado
  - 5 `'Parcialmente Otorgado\r\n'` (2 contratos)
  - 6 Sin Afectar (10)

  El SP devuelve esa descripción en `ESTATUS_OTORGAMIENTO`. En `ESTATUS_OTORGAMIENTO2` devuelve
  Otorgado o No Otorgado según si hay fecha de otorgamiento.
- En el Excel, los 4.593 contratos CANCELADOS figuran como "Otorgado". Criterio confirmado: un
  cancelado se informa como "Otorgado".

## Goals / Non-Goals

**Goals:**
- Tener los dos lados con 21.367 filas, emparejadas 1 a 1, con las 6 columnas cargadas.
- Medir, por columna, cuántas filas coinciden y cuántas difieren, cada número con la consulta que lo
  da.
- Agrupar las diferencias por causa y conciliar la suma de cada columna contra los totales de la
  contadora.

**Non-Goals:**
- Corregir el SP. Las causas del lado del SP se documentan y salen en un change aparte.
- Volver a comparar las columnas que ya se conciliaron.

## Decisions

1. **Emparejar por folio fiscal, con un control por contrato y artículo.**
   - JK: `TMP_ISR_V2_JK.CFDI_SP_NUEVO`, recargado desde el SP actual. Excel: `FACTURA_CFDI`.
   - La 6904 probó que el par es 1 a 1 en las 21.363 filas, y el cambio n agrega los 4 de $1 con el
     folio de su renglón.
   - Control: `MOVID` y artículo deben coincidir en cada par (ATAU-5000 de JK = ATAU-4820 de
     Intelisis).
   - Alternativa descartada: emparejar por contrato y artículo como llave principal. No es único en
     las propuestas con dos productos del mismo artículo (los 11 pares PVA de la corrida 15).

2. **Cargar el Excel con un `UPDATE` por `NRO_FILA`, no recargar la tabla.**
   - Se agregan 6 columnas a `TMP_ISR_V2_EXCEL`: `SALDO_TOTAL`, `DEV_SIN_IVA`, `DEV_IVA`,
     `CANC_SIN_IVA`, `CANC_IVA` y `ESTATUS_OTORGAMIENTO`.
   - Las llena un script generado desde el Excel con Python (`openpyxl`, solo lectura).
   - Es un `UPDATE` por PK por fila, en lotes con `COMMIT`, como `02-carga-todo.sql`.
   - Alternativa descartada: volver a cargar los 43 lotes completos. Repite datos ya validados y
     arriesga cambiar lo que ya está conciliado.

3. **La fila 14926 se borra, no solo se excluye.** Así lo pide la tarea, y los conteos dan 21.367
   contra 21.367 sin tener que filtrar. Las 4 filas de $1 pasan a `EXCLUIR` = 0, porque ya no son
   diferencia.

4. **Recargar JK con un `MERGE` desde el SP.**
   - Se agregan a `TMP_ISR_V2_JK` las 6 columnas, más `ESTATUS_OTORGAMIENTO2` y `ESTADO`.
   - El `MERGE` es por `COD_CONTRATO`: actualiza las 21.363 filas e inserta los 4 contratos del
     cambio n, también con `CFDI_SP_NUEVO` y `ARTICULO`.
   - Se conservan `ARTICULO` y `CFDI_ART`, que se calcularon con un `MERGE` pesado en la 6904.
   - Corre el SP una vez. Lo ejecuta el desarrollador en IBExpert (memoria de consultas pesadas).

5. **Cómo se compara cada columna.**
   - Importes: `ABS(COALESCE(excel, 0) − COALESCE(jk, 0)) >= 1` cuenta como diferencia, la misma
     tolerancia de las corridas 7 a 15. Además, se informa aparte cuántas filas difieren en más de
     0,01, para no esconder diferencias de centavos.
   - Otorgamiento: `UPPER(TRIM(REPLACE(REPLACE(x, ASCII_CHAR(13), ''), ASCII_CHAR(10), '')))` en los
     dos lados. Se compara el Excel contra `ESTATUS_OTORGAMIENTO` y, como segunda lectura, contra
     `ESTATUS_OTORGAMIENTO2`.
   - En el diagnóstico, una diferencia en un contrato que JK tiene cancelado (`ESTADO`) se clasifica
     como "SP no aplica el criterio cancelado = Otorgado".

6. **Las consultas por MCP solo leen las `TMP_ISR_V2_*`.** Ya están llenas y tienen índices por
   folio y `MOVID`, así que nada recorre tablas grandes del sistema. Si el diagnóstico de un grupo
   necesita mirar `CUOTAS`, `MIG_*` o el SP, se hace sobre un puñado de contratos de ejemplo o se le
   pasa la consulta al desarrollador.

7. **Dónde van los scripts.** Van en `workspace/ISR/carga-v2/` (06 en adelante), como los 01 a 05 de
   la 6904, no en `db-scripts/`. Solo tocan tablas de trabajo `TMP_` que ya existen, y su borrado ya
   está en `99-tmp-drop.sql`.
   - El agente aplica las sentencias cortas (`DELETE` de la fila 14926, `ALTER TABLE ADD`, `UPDATE`
     de `EXCLUIR`), con ok del desarrollador, por `firebird-clientes` y
     `change: "apt-tarea-6937-isr-cruce-saldo-otorgamiento"`.
   - El desarrollador corre en IBExpert los scripts de carga masiva y el `MERGE` del SP.

## Risks / Trade-offs

- **[Riesgo] El Excel tiene celdas vacías y valores con muchos decimales (por ejemplo
  `-2.41e-05`).**
  → Mitigación: celda vacía = NULL en la tabla y `COALESCE(..., 0)` al comparar. Los números se
  escriben con `repr` (sin notación científica en el SQL) y se verifica que la suma de cada columna
  en la tabla sea igual a la suma calculada en Python.
- **[Riesgo] Al recargar el SP, el folio de algún contrato puede ser distinto del de la 6904.**
  → Mitigación: control de que siguen las 21.367 filas emparejadas por folio, sin `CFDI_SP_NUEVO`
  nulo ni repetido. Si falla, se para antes de comparar.
- **[Riesgo] El saldo es "al corte", pero el SP corre hoy.** Un ajuste o cobro cargado después del
  2026-11-23 movería la línea de base.
  → Mitigación: la suma de cada columna en `TMP_ISR_V2_JK` se compara con los totales del SP de la
  tabla del proposal. Si difieren, se explica antes de diagnosticar.
- **[Trade-off] Tolerancia 1.** Agrupa redondeos, pero puede ocultar diferencias chicas reales.
  Se compensa informando también el conteo con 0,01.

## Open Questions

- ¿A quién le corresponde informar las diferencias que resulten ser del Excel: a Contabilidad, a
  Intelisis o a los dos? No cambia las tasks: es el destinatario del documento final.

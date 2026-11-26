**Tarea JKmate:** #6937 -- Comparar ISR Intelisis vs JakeMate: saldo, devoluciones, cancelaciones y estatus de otorgamiento (carga-v2)
**Ticket JKmate:** #72215 -- Reportes Fiscales

# Proposal

## Why

La tarea 6904 dejó iguales la cantidad de filas, el contrato, el artículo y el folio fiscal entre el
Excel ISR de Intelisis ("2026 Analisis Contratos al 31 de DIC Inicial (Depurado)", hoja `BD COBROS
actual`) y `PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')`. Pero la contadora informa
diferencias en los totales de saldo, devoluciones y cancelaciones. Sus totales salen exactamente del
Excel. La copia CXC de CEN6267 no tiene saldo, devolución ni cancelación, así que da igual si se
cuenta o no. El 2026-11-24 se borró del archivo del Excel, por eso desde la fila 14926 cada renglón
quedó una fila más arriba que su `NRO_FILA` en la carga.

| Columna | Excel (contadora) | SP actual | Excel − SP |
|---|---:|---:|---:|
| `SALDO_TOTAL` | 147.583.361,91 | 147.982.798,96 | −399.437,05 |
| `DEVOLUCIONCONTRATOSINIVA` | 809.066,89 | 771.164,60 | +37.902,29 |
| `DEVOLUCIONCONTRATOIVA` | 35.521,14 | 35.521,14 | 0 |
| `IMPORTECANCELACIONSINIVA` | 98.148.073,70 | 97.745.860,65 | +402.213,05 |
| `IMPORTECANCELACIONIVA` | 6.223.530,11 | 6.201.420,02 | +22.110,09 |

SP actual = `workspace/ISR/carga-v2/linea-base-1.3.txt` más lo que aportó el cambio n (cancelación
+8,6207 / +1,3793).

Los importes ya se conciliaron contra la versión anterior del Excel (corridas 5 a 15 de
`apt-isr-intelsis-cruce-importes`). Con las diferencias de esas corridas se cargaron los ajustes de
`ISR_AJUSTES`. Por eso, lo esperable es que solo queden las diferencias aceptadas, en particular la
situación C (contratos cancelados en enero de 2026: JK informa saldo, el Excel informa cancelación).
La diferencia de devolución sin IVA (+37.902,29) no se explica con esas diferencias. Además, el
estatus de otorgamiento nunca se comparó.

## What Changes

- Quitar de `TMP_ISR_V2_EXCEL` la fila 14926 (CEN6267, copia CXC), para que el Excel y el SP queden
  con 21.367 filas cada uno.
- Agregar a `TMP_ISR_V2_EXCEL` las 6 columnas a comparar y cargarlas desde el Excel: Saldo Total,
  devolución e importe de cancelación (sin IVA e IVA) y "Estatus del contrato" (otorgamiento).
- Recargar `TMP_ISR_V2_JK` desde el SP actual (hoy tiene 21.363 filas, cargadas antes del cambio n)
  con las mismas 6 columnas más `ESTATUS_OTORGAMIENTO2`.
- Emparejar los renglones por folio fiscal y comparar columna por columna, con tolerancia 1 en los
  importes.
- Diagnosticar cada grupo de diferencias: causa (SP, dato de JK o Excel), con ejemplos, y conciliar
  los totales contra los que informa la contadora.
- Dejar el resultado en `docs/explorations/isr-intelsis-v2-saldo-devol-canc-otorgamiento.md`.
  Lo que corresponda al Excel se informa a Contabilidad o a Intelisis. Lo que corresponda al SP se
  propone como un change aparte.

Criterio confirmado por el desarrollador (2026-11-24): un contrato **cancelado** se informa como
**"Otorgado"**, como hace el Excel.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

Ninguna. Es un change de análisis: no cambia el comportamiento de ningún objeto del sistema
(`skip_specs: true`). Si el diagnóstico pide corregir `PROC_CONSULTA_ISR_TEPIC`, ese change aparte
modificará `proc_consulta_isr_tepic/consulta-isr`.

## Impact

- **Formularios / código:** ninguno. No se toca `JK3-ADA/Forms/` ni ningún evento.
- **Tools MCP de estructura:** ninguna.
- **Base de datos (tepic-prod):** sin cambios de esquema en objetos del sistema. Solo se escribe en
  las tablas de trabajo `TMP_ISR_V2_EXCEL` y `TMP_ISR_V2_JK`: `DELETE` de una fila, `ALTER TABLE ADD`
  de columnas, `UPDATE` y recarga. Se borran en la limpieza de diciembre (`99-tmp-drop.sql`, ya
  incluidas). `PROC_CONSULTA_ISR_TEPIC` solo se lee.
- **Dependencias nuevas:** ninguna.
- **Fuera de alcance:**
  - modificar `PROC_CONSULTA_ISR_TEPIC` o `PROC_COBROS_ACT`;
  - las columnas ya conciliadas (contrato, artículo, folio, total);
  - el borrado de las `TMP_ISR_V2_*`.

# Proposal

Ticket: 72215 (Reportes Fiscales, DESARROLLO URBANO DE TEPIC). Tarea: 6893. Sigue a
`apt-isr-intelsis-cruce-importes` (copia `TMP_PROC_COBROS_ACT` v10, corrida 15).

## Why

Con el ciclo de importes cerrado, el reporte de ISR de JakeMate coincide con el Excel de Intelisis
para 2025. Solo quedan diferencias aceptadas. Pero esa lógica vive en objetos `TMP_` de tepic-prod:
el SP `TMP_PROC_COBROS_ACT` y las tablas `TMP_ISR_AJUSTES` y `TMP_ABONOS_MIG_MOV`. Esos objetos se
borran con `99-tmp-drop.sql`. Ahora empieza una etapa de reportes gerenciales y de cruces con otros
informes, que necesita una fuente permanente. Además, el nombre `PROC_COBROS_ACT` ya no describe lo
que hace el SP.

## What Changes

- Tabla permanente nueva `ISR_AJUSTES`: ajustes por contrato, ejercicio y concepto. Tiene la misma
  estructura que `TMP_ISR_AJUSTES` y se carga una sola vez con sus 3.444 filas del ejercicio 2025.
- Tabla permanente nueva `ISR_ABONOS_MIG`: movimientos de Intelisis (Cobro, Aplicación, Nota Crédito,
  Endoso, Reasignación) que aplican los documentos de cada propuesta, con el crédito JK asignado. Es
  una copia de `TMP_ABONOS_MIG_MOV` (1.252.761 filas) con sus índices. Los datos migrados ya no
  cambian, así que una foto alcanza.
- SP nuevo `PROC_CONSULTA_ISR_TEPIC(FECHA_HASTA, FECHA_CORTE)`. Es una copia de
  `TMP_PROC_COBROS_ACT` v10, con la misma firma y las mismas columnas de salida, pero lee de las dos
  tablas `ISR_`. El resultado sobre 2025 tiene que ser idéntico al de la v10.
- Los objetos `TMP_` se mantienen una semana más, hasta ≈ 2026-11-28 (task 5.2 de
  `apt-isr-intelsis-cruce-importes`, postergada), porque sirven para comparar.
- **Fuera de este change:** la eliminación de `PROC_COBROS_ACT` la hace el desarrollador. También
  queda afuera la subida al repositorio de migraciones: lo impide la excepción de tepic-prod vigente
  hasta ≈ 2026-12-01, y la subida la hace el desarrollador después.

## Capabilities

### New Capabilities

- `proc_consulta_isr_tepic/consulta-isr`: el reporte de ISR por contrato de Tepic
  (`PROC_CONSULTA_ISR_TEPIC`) y sus fuentes permanentes (`ISR_AJUSTES`, `ISR_ABONOS_MIG`).

### Modified Capabilities

(ninguna: `proc_cobros_act/cruce-isr-intelsis` describe el cruce temporal y no cambia)

## Impact

- **Código/formulario afectado:** ninguno. No se toca ningún formulario de `JK3-ADA/Forms/`.
- **Tools MCP de estructura:** no aplica.
- **Cambios de BD (tepic-prod, excepción de la memoria `trabajo-en-tepic-prod`):**
  - `CREATE TABLE ISR_AJUSTES` e `ISR_ABONOS_MIG`, con sus cargas desde las `TMP_`.
  - `CREATE PROCEDURE PROC_CONSULTA_ISR_TEPIC`.
  - Scripts en `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/` (01 a 04). La carga de
    `ISR_ABONOS_MIG` la corre el desarrollador en SQLHammer.
- **Consumidores de `PROC_COBROS_ACT`** (`JKMT_DONDE_SE_USA('PROC_COBROS_ACT', NULL, NULL, NULL)` en
  tepic-prod, 2026-11-21): **ninguno**, según esa función y `RDB$DEPENDENCIES`. **Corrección
  2026-11-23 (tarea 6893):** sí lo usaban el panel 913 "ISR" (`PANELES`) y su webservice 111741876.
  Esa función no los detecta. Los dos pasan a `PROC_CONSULTA_ISR_TEPIC` (task 5.1). Después de eso,
  borrarlo no rompe nada del sistema.
  Quien lo corra a mano (IBExpert, SQLHammer, planillas) tiene que pasar a usar
  `PROC_CONSULTA_ISR_TEPIC`, que tiene la misma firma.
- **Dependencias nuevas en `dependencias.json`:** ninguna.

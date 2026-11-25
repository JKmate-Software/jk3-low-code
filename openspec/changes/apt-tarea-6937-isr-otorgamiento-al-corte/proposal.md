**Tarea JKmate:** #6937 -- Comparar ISR Intelisis vs JakeMate: saldo, devoluciones, cancelaciones y estatus de otorgamiento (carga-v2)
**Ticket JKmate:** #72215 -- Reportes Fiscales

# Proposal

## Why

El análisis `apt-tarea-6937-isr-cruce-saldo-otorgamiento` comparó el estatus de otorgamiento de
`PROC_CONSULTA_ISR_TEPIC('2025-12-31', '2024-12-31')` contra el Excel de Intelisis. Encontró
**291 renglones distintos** de 21.367. Ver `docs/explorations/isr-intelsis-v2-saldo-devol-canc-otorgamiento.md`
y `docs/explorations/isr-intelsis-v2-diferencias-por-caso-contabilidad.md`.

La causa principal es que el SP informa el estatus **actual** del contrato
(`CONTRATOS.COD_ESTADO_OTORGAMIENTO`), no el que tenía a la fecha de corte:

- 250 renglones figuran como otorgados o parcialmente otorgados por servicios realizados en 2026
  (caso 3).
- 11 contratos cancelados figuran como "No Otorgado". El criterio que confirmó el desarrollador el
  2026-11-24 es que un contrato cancelado se informa como "Otorgado" (caso 5).
- El código 5 de `ESTADOS_OTORGAMIENTOS` es `'Parcialmente Otorgado'` con un CR/LF al final.

El change del análisis queda abierto por si Contabilidad cambia de criterio sobre los importes. Este
change solo corrige el otorgamiento.

## What Changes

- `PROC_CONSULTA_ISR_TEPIC` (cambio o) informa `ESTATUS_OTORGAMIENTO` a la fecha `FECHA_HASTA`:
  - contrato cancelado con baja nula o anterior o igual a `FECHA_HASTA`: **"Otorgado"**;
  - si no, contrato cuyo primer servicio es **posterior** a `FECHA_HASTA`: **"No Otorgado"**;
  - si no, la descripción actual, sin CR/LF. Un contrato sin servicios conserva su estatus.
- Misma firma y mismas columnas de salida. No cambian los importes, `ESTATUS_OTORGAMIENTO2` ni
  `FECHA_DE_OTORGAMIENTO`.
- Resultado simulado sobre las tablas del análisis: las diferencias de otorgamiento bajan de
  **291 a 44**.
  - 9 son de la situación C (cancelados en enero de 2026). Contabilidad ya aceptó la opción B: JK
    está bien.
  - 17 son renglones que el Excel da como "Otorgado" por un servicio de enero de 2026 (del 06/01 al
    20/01). Con la opción B, JK está bien.
    **14 de ellos hoy coinciden con el Excel y pasan a diferir**: PVA2569 (2), BR4545, PVA2513,
    CEN6270 (2), BR4529, CEN7027 (2), MA10969, MA5212 SERV-0005, FRE861 (2) y CEN6923.
  - 10 son locales "Parcialmente Otorgado" con servicio hasta 2025 (caso 6). Siguen como están: es
    una pregunta pendiente a Contabilidad.
  - 8 son contratos otorgados sin ningún servicio (caso 7). Siguen como están, pendientes de
    revisión.

## Capabilities

### New Capabilities

Ninguna.

### Modified Capabilities

- `proc_consulta_isr_tepic/consulta-isr`: se agrega el requisito del estatus de otorgamiento a la
  fecha de corte.

## Impact

- **Formularios / código:** ninguno de `JK3-ADA/Forms/`. El reporte lo consumen el panel 913 "ISR"
  (`PANELES`) y el webservice 111741876 (`METODOS_WEBSERVICES`), según
  `db-scripts/PROC_CONSULTA_ISR_TEPIC/aplicados/20261123-05-panel-isr-proc-consulta-isr-tepic.sql`.
  Riesgo **MEDIO**: cambia la lógica interna, con la misma firma.
  `JKMT_DONDE_SE_USA('PROC_CONSULTA_ISR_TEPIC', ...)` en tepic-prod no devuelve consumidores en
  eventos.
- **Tools MCP de estructura:** ninguna.
- **Base de datos (tepic-prod, excepción `trabajo-en-tepic-prod`):**
  - `CREATE OR ALTER PROCEDURE PROC_CONSULTA_ISR_TEPIC`:
    `db-scripts/PROC_CONSULTA_ISR_TEPIC/pendientes/apt-tarea-6937-isr-otorgamiento-al-corte.sql`.
  - Respaldo: `rollback/apt-tarea-6937-isr-otorgamiento-al-corte-rollback.sql`.
  - Sin cambios de esquema.
- **Dependencias nuevas:** ninguna.
- **Dependencia de datos:** la validación usa `TMP_ISR_V2_EXCEL` y `TMP_ISR_V2_JK`. Hay que aplicar
  y validar este change **antes** del `99-tmp-drop.sql` (task 6.1 de `apt-proc-consulta-isr-tepic`,
  prevista para ≈ 2026-11-28).

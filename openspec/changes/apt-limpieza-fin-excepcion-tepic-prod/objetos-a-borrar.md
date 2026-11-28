# Objetos a borrar en tepic-prod al terminar la excepción

La excepción vence alrededor del 2026-12-01: hasta entonces se trabaja directo en tepic-prod sobre las
SPs de DIOT, ISR y Recupero de IVA. Mientras tanto, cada change que deje un objeto descartable en prod
lo anota acá, sin borrarlo.

**Cómo anotar un objeto:**
- **Formato:** una fila por objeto, con el change que lo creó y la condición para poder borrarlo.
- **Al borrarlo:** se mueve a "Borrados", con la fecha.

## Confirmados

| Objeto | Tipo | Origen (change / task) | Condición para borrar | Sentencia |
|---|---|---|---|---|
| `TMP_NCD_ALI_3DEC_BKP` | Tabla | `apt-tarea-6957-ajuste-asientos-nc-dobles`, ex 0.3 (respaldo de la corrección de alícuotas, design D7) | Que el área de NC haya reintentado el timbrado de las NC rechazadas del lote del 25/11/2026 y que ninguna siga sin timbrar por CFDI40119/40221 (ex 0.2 de 6957). Se verifica con `TIMBRADOS_XML_WS` con UUID, con la consulta de la exploración. Pasado ese punto el respaldo ya no sirve de rollback. | `DROP TABLE TMP_NCD_ALI_3DEC_BKP;` (paso 5 de `db-scripts/TEPIC_NCDOBLES_REHACER/otras-bases/tepic-prod-corregir-iva-alicuotas-3dec.sql`) |
| `TMP_NCP_REVERTIR` | Procedure | `apt-tarea-6979-refacturar-nc-desc-sin-prorrateo`, task 5.1 (rollback de la refacturación) | Que el change 6979 esté archivado y todas las NC nuevas estén timbradas (ya no se puede revertir por datos). | `DROP PROCEDURE TMP_NCP_REVERTIR;` (paso 99 de `db-scripts/TEPIC_NCDESC_REHACER/otras-bases/tepic-prod-02-refacturar-nc-desc.sql`) |
| `TMP_NCP_REFACTURAR` | Procedure | Ídem, task 5.1 | Que el change 6979 esté archivado (refacturación terminada, task 5.4) | `DROP PROCEDURE TMP_NCP_REFACTURAR;` (ídem) |
| `TMP_EX_NCP_CONTROL` | Excepción | Ídem, task 5.1 | Ídem, después de `TMP_NCP_REFACTURAR` y `TMP_NCP_REVERTIR` | `DROP EXCEPTION TMP_EX_NCP_CONTROL;` (ídem) |
| `TMP_NCP_RELEVAR` | Procedure | `apt-tarea-6979-refacturar-nc-desc-sin-prorrateo`, task 1.1 (relevamiento de NC por descuento) | Que el change 6979 esté archivado (refacturación terminada, task 5.4). Va antes que sus tablas. | `DROP PROCEDURE TMP_NCP_RELEVAR;` (paso 99 de `db-scripts/TEPIC_NCDESC_REHACER/otras-bases/tepic-prod-01-relevamiento-nc-desc.sql`) |
| `TMP_NCP_ESPERADO` | Tabla | Ídem | Ídem | `DROP TABLE TMP_NCP_ESPERADO;` (ídem) |
| `TMP_NCP_ORIGEN` | Tabla | Ídem. La usa también `TMP_NCP_REFACTURAR` (task 5.1): borrarla después de ese SP | Ídem | `DROP TABLE TMP_NCP_ORIGEN;` (ídem) |
| `TMP_T7013_CARGAR_AJUSTE` | Procedure | `apt-tarea-7013-asientos-ajuste-nc`, task 2.2 (carga de los asientos de ajuste) | Que el change 7013 esté archivado y la contadora ya no pida revertir ni recargar un asiento. Va antes que la excepción y las tablas. | `DROP PROCEDURE TMP_T7013_CARGAR_AJUSTE;` (paso 99 de `db-scripts/TEPIC_AJUSTES_NC_T7013/otras-bases/tepic-prod-02-estructura.sql`) |
| `TMP_EX_T7013_CONTROL` | Excepción | Ídem | Ídem, después de `TMP_T7013_CARGAR_AJUSTE` | `DROP EXCEPTION TMP_EX_T7013_CONTROL;` (ídem) |
| `TMP_T7013_AJ_CC` | Tabla | Ídem (staging) | Ídem | `DROP TABLE TMP_T7013_AJ_CC;` (ídem) |
| `TMP_T7013_AJ_CUENTA` | Tabla | Ídem (staging) | Ídem | `DROP TABLE TMP_T7013_AJ_CUENTA;` (ídem) |
| `TMP_NCP_UNIVERSO` | Tabla | Ídem | Ídem | `DROP TABLE TMP_NCP_UNIVERSO;` (ídem) |

### Script `99-tmp-drop.sql` (ex task 6.1 de `apt-proc-consulta-isr-tepic`)

Los 28 objetos siguientes se borran con
`openspec/changes/archive/2026-11-23-apt-isr-intelsis-cruce-importes/sql-prod/99-tmp-drop.sql`, en el
orden del script (inverso de dependencias).

**Antes de correrlo:**
- copiar al documento de diferencias (`docs/explorations/isr-intelsis-cruce-importes-diferencias.md`)
  el contenido de `TMP_CRUCE_ISR_CORRIDAS`;
- exportar `TMP_CUOTAS_INFLADAS` (respaldo del rollback de `correcciones/01-cuotas-infladas-migracion`);
- `TMP_ISR_AJUSTES` ya está copiada en `ISR_AJUSTES` (3.444 filas verificadas por concepto): exportarla es
  opcional.

**Al correrlo:** el encabezado del script nombra a `apt-isr-intelsis-cruce-importes`, pero cada
sentencia lleva `change: "apt-limpieza-fin-excepcion-tepic-prod"`. Si no se cumple la condición de los
3 objetos de la tarea 6933, se corren las primeras 25 sentencias y esas 3 quedan para después.

| Objeto | Tipo | Origen (change / task) | Condición para borrar | Sentencia |
|---|---|---|---|---|
| `PROC_COBROS_ACT` | Procedure | Reemplazado por `PROC_CONSULTA_ISR_TEPIC` (`apt-proc-consulta-isr-tepic`; decisión del desarrollador del 2026-11-22) | Cumplida: sin consumidores desde la task 5.1 de `apt-proc-consulta-isr-tepic` (el panel 913 y el ws 111741876 usan el SP nuevo) y sin dependientes en `RDB$DEPENDENCIES`. Confirmarlo otra vez con `get_dependencies` antes del drop. Respaldo: `sql-prod/99-rollback-proc-cobros-act.sql`. | `DROP PROCEDURE PROC_COBROS_ACT;` |
| `TMP_REGENERAR_COBROS_ACT` | Procedure | `apt-isr-intelsis-cruce-cobros-act` / `apt-isr-intelsis-cruce-importes` | Los requisitos de arriba | Script |
| `TMP_CRUCE_IMPORTES` | Procedure | Ídem | Ídem | Script |
| `TMP_EMPAREJAR_ISR` | Procedure | Ídem | Ídem | Script |
| `TMP_PROC_COBROS_ACT` | Procedure | Ídem (v10, reemplazada por `PROC_CONSULTA_ISR_TEPIC`) | Ídem; depende de `TMP_ABONOS_MIG_MOV` y `TMP_ISR_AJUSTES`, por eso va antes | Script |
| `TMP_CRUCE_ISR` | Procedure | Ídem | Ídem | Script |
| `TMP_ISR_AJUSTES` | Tabla | Ídem | Ídem (ya copiada en `ISR_AJUSTES`) | Script |
| `TMP_ABONOS_MIG_MOV` | Tabla | Ídem | Ídem (ya copiada en `ISR_ABONOS_MIG`) | Script |
| `TMP_ABONOS_MIG_DELTA` | Tabla | Ídem | Ídem | Script |
| `TMP_ABONOS_MIG_CUOTA` | Tabla | Ídem | Ídem | Script |
| `TMP_ABONOS_MIG_CONTRATO` | Tabla | Ídem | Ídem | Script |
| `TMP_ABONOS_MIG_ANIO` | Tabla | Ídem | Ídem | Script |
| `TMP_CUOTAS_INFLADAS` | Tabla | Ídem | Exportada antes | Script |
| `TMP_CRUCE_IMP_HIST` | Tabla | Ídem | Los requisitos de arriba | Script |
| `TMP_ISR_PAR` | Tabla | Ídem | Ídem | Script |
| `TMP_CRUCE_ISR_HIST` | Tabla | Ídem | Ídem | Script |
| `TMP_CRUCE_ISR_CORRIDAS` | Tabla | Ídem | Contenido copiado al documento de diferencias | Script |
| `TMP_COBROS_ACT_RES` | Tabla | Ídem | Los requisitos de arriba | Script |
| `TMP_ISR_INTELSIS` | Tabla | Ídem | Ídem | Script |
| `TMP_ISR_V2_EXCEL` | Tabla | `apt-tarea-6904-isr-cfdi-por-articulo` (cruce del Excel "Depurado") | Ídem | Script |
| `TMP_ISR_V2_JK` | Tabla | Ídem | Ídem | Script |
| `TMP_CORREGIR_TASA0_PROVEEDOR` | Procedure | DIOT, `db-scripts/exportar_diot/otras-bases/` | Sin dependientes | Script |
| `TMP_CORREGIR_IVA_CONSTRUCCION` | Procedure | Ídem | Ídem | Script |
| `TMP_CORREGIR_IVA_FACTURAS_ART` | Procedure | Ídem | Ídem | Script |
| `TMP_CORREGIR_IVA_LOTE_ART` | Procedure | Ídem | Ídem | Script |
| `PROC_FIX_TRASLADOS_ANT_CLI` | Procedure | `apt-tarea-6933-traslados-anticipos-duplicados` (archivado), ex 7.2 | Tasks 6.2 (volver a simular con los SP en tepic-prod) y 7.1 (contabilidad registró los asientos de ajuste) de ese change. Al borrar `FIX_TRASL_ANT_CLI_RESP` ya no se pueden revertir los datos. | Script (antepenúltima) |
| `FIX_TRASL_ANT_CLI_RESP` | Tabla | Ídem | Ídem | Script (penúltima) |
| `FIX_TRASL_ANT_CLI_CASOS` | Tabla | Ídem | Ídem | Script (última) |

## Candidatos por confirmar

Inventario del 2026-11-26 en tepic-prod: tablas y SPs con prefijo `TMP_`/`BKP_` que por el nombre
parecen de los trabajos de esta excepción (ISR, cobros, cruces, Recupero de IVA). No se sabe con
certeza qué los creó. Los `TMP_` del cruce ISR del inventario pasaron a "Confirmados" (script
`99-tmp-drop.sql`).

**Antes de mover uno a "Confirmados":**
- que el desarrollador confirme que no se usa;
- revisar `get_dependencies`.

**No se borran:**
- `ISR_AJUSTES` y `ISR_ABONOS_MIG`: son tablas productivas de `PROC_CONSULTA_ISR_TEPIC`;
- `ARTICULOS.OMITIR_EN_DIOT`: es una columna productiva.
- `TEPIC_NCDESC_REHACER` (change `apt-tarea-6979-refacturar-nc-desc-sin-prorrateo`): es la traza de la
  refacturación de NC por descuento (original y nueva por NC). Queda como `TEPIC_NCDOBLES_REHACER`.

| Objeto | Tipo | Pista |
|---|---|---|
| `TMP_CRUCES_RECUPERO_IVA` | Tabla | Recupero de IVA |
| `BKP_PROC_20261106` | Tabla | Respaldo del 06/11/2026 |
| `HIS_BEN_PAGO_COB_BKP_20261106` | Tabla | Respaldo del 06/11/2026 |

Hay más objetos `TMP_*` en tepic-prod, más viejos o ajenos a la excepción: unas 25 SPs y 10 tablas
(`TMP_CLIENTES`, `TMP_CORREGIR_IVA_*`, `TMP_REHACER_ASIENTO`...). No se listan: quedan fuera de este
change, salvo que el desarrollador los sume.

## Otras bases: tepic-isr (copia de prod del 25/11/2026)

Son objetos descartables que quedaron en la copia, no en prod. Los borra el desarrollador a mano (DDL
en IBExpert/isql) o el agente con su ok, siempre con `base: "tepic-isr"`.

| Objeto | Tipo | Origen (change / task) | Condición para borrar | Sentencia (en este orden) |
|---|---|---|---|---|
| `TMP_NCD_REGENERAR`, `TMP_NCD_CARGAR` | Procedures | `apt-tarea-6957-ajuste-asientos-nc-dobles`, ex 5.1 | Que la contadora confirme que tiene el Excel `docs/explorations/6957-ajuste-asientos-nc-dobles.xlsx` y que no haga falta volver a consultar el detalle. | `DROP PROCEDURE TMP_NCD_REGENERAR;` `DROP PROCEDURE TMP_NCD_CARGAR;` |
| `TMP_NCD_ASI_NUEVO`, `TMP_NCD_ASI_ACTUAL`, `TMP_NCD_UNIVERSO` | Tablas | Ídem | Ídem, después de los procedures | `DROP TABLE TMP_NCD_ASI_NUEVO;` `DROP TABLE TMP_NCD_ASI_ACTUAL;` `DROP TABLE TMP_NCD_UNIVERSO;` (paso 99 de `db-scripts/TEPIC_NCDOBLES_REHACER/otras-bases/tepic-test-01-regenerar-asientos-ncdobles.sql`) |

`TMP_NCD_ALI_3DEC_BKP` también existe en `tepic-isr`, porque vino con el backup. Se puede borrar
junto con estos sin esperar el timbrado: la copia no se usa como rollback.

## Otras bases: tepic-test (copia de prod del 26/11/2026, ensayo de la tarea 6979)

El 26/11/2026, la copia en la que se ensayó la #6979 estaba en el alias `tepic-test`
(`jardinestepictest.fdb`). Según el desarrollador, es la misma copia de `tepic-isr` con otro nombre: tiene
los `TMP_NCD_*` de la #6957 y datos hasta el 26/11/2026 a las 10:22. Antes de borrar, confirmá con
`list-databases` y con `RDB$RELATIONS` en qué alias están los objetos.

Además de los objetos, en esta copia quedaron 1.782 NC refacturadas, con sus cancelaciones y sus asientos
de módulo regenerados. Es un ensayo y no se revierte.

| Objeto | Tipo | Origen (change / task) | Condición para borrar | Sentencia (en este orden) |
|---|---|---|---|---|
| `TMP_NCP_REGENERAR`, `TMP_NCP_CARGAR` | Procedures | `apt-tarea-6979-refacturar-nc-desc-sin-prorrateo`, tasks 4.1–4.4 | Que la contadora confirme que tiene `docs/explorations/6979-ajuste-asientos-nc-desc-prorrateo.xlsx` | `DROP PROCEDURE TMP_NCP_REGENERAR;` `DROP PROCEDURE TMP_NCP_CARGAR;` |
| `TMP_NCP_ASI_NUEVO`, `TMP_NCP_ASI_ACTUAL`, `TMP_NCP_ASI_UNIVERSO` | Tablas | Ídem | Ídem, después de los procedures | `DROP TABLE TMP_NCP_ASI_NUEVO;` `DROP TABLE TMP_NCP_ASI_ACTUAL;` `DROP TABLE TMP_NCP_ASI_UNIVERSO;` |
| `TMP_NCP_REFACTURAR`, `TMP_NCP_REVERTIR`, `TMP_NCP_RELEVAR` | Procedures | Ídem, tasks 3.1–3.3 | Que el change 6979 esté archivado | `DROP PROCEDURE TMP_NCP_REVERTIR;` `DROP PROCEDURE TMP_NCP_REFACTURAR;` `DROP PROCEDURE TMP_NCP_RELEVAR;` |
| `TMP_EX_NCP_CONTROL` | Excepción | Ídem | Ídem, después de los procedures | `DROP EXCEPTION TMP_EX_NCP_CONTROL;` |
| `TEPIC_NCDESC_REHACER`, `TMP_NCP_ESPERADO`, `TMP_NCP_ORIGEN`, `TMP_NCP_UNIVERSO` | Tablas | Ídem | Ídem. En la copia no hace falta conservar `TEPIC_NCDESC_REHACER` como traza | `DROP TABLE TEPIC_NCDESC_REHACER;` `DROP TABLE TMP_NCP_ESPERADO;` `DROP TABLE TMP_NCP_ORIGEN;` `DROP TABLE TMP_NCP_UNIVERSO;` |

## Borrados

| Objeto | Tipo | Fecha | Modo |
|---|---|---|---|

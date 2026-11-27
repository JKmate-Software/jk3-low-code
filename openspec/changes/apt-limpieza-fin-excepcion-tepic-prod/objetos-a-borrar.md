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
| `PROC_COBROS_ACT` | Procedure | Reemplazado por `PROC_CONSULTA_ISR_TEPIC` (`apt-proc-consulta-isr-tepic`) | El desarrollador confirma que ya nada lo usa (webservice/formulario) y `get_dependencies` no devuelve dependientes. | `DROP PROCEDURE PROC_COBROS_ACT;` |

## Candidatos por confirmar

Inventario del 2026-11-26 en tepic-prod: tablas y SPs con prefijo `TMP_`/`BKP_` que por el nombre
parecen de los trabajos de esta excepción (ISR, cobros, cruces, Recupero de IVA). No se sabe con
certeza qué los creó.

**Antes de mover uno a "Confirmados":**
- que el desarrollador confirme que no se usa;
- revisar `get_dependencies`.

**No se borran:**
- `ISR_AJUSTES` y `ISR_ABONOS_MIG`: son tablas productivas de `PROC_CONSULTA_ISR_TEPIC`;
- `ARTICULOS.OMITIR_EN_DIOT`: es una columna productiva.

| Objeto | Tipo | Pista |
|---|---|---|
| `TMP_PROC_COBROS_ACT` | Procedure | Variante de `PROC_COBROS_ACT` |
| `TMP_REGENERAR_COBROS_ACT` | Procedure | Cobros ACT |
| `TMP_COBROS_ACT_RES` | Tabla | Cobros ACT |
| `TMP_CRUCE_ISR` | Procedure | Cruce ISR |
| `TMP_EMPAREJAR_ISR` | Procedure | Cruce ISR |
| `TMP_CRUCE_IMPORTES` | Procedure | Cruce ISR / importes |
| `TMP_CRUCE_ISR_CORRIDAS` | Tabla | Cruce ISR |
| `TMP_CRUCE_ISR_HIST` | Tabla | Cruce ISR |
| `TMP_CRUCE_IMP_HIST` | Tabla | Cruce de importes |
| `TMP_ISR_AJUSTES` | Tabla | ISR (no confundir con `ISR_AJUSTES`) |
| `TMP_ISR_INTELSIS` | Tabla | ISR Intelsis |
| `TMP_ISR_PAR` | Tabla | ISR |
| `TMP_ISR_V2_EXCEL` | Tabla | ISR v2 |
| `TMP_ISR_V2_JK` | Tabla | ISR v2 |
| `TMP_ABONOS_MIG_ANIO` | Tabla | Abonos migrados (ISR) |
| `TMP_ABONOS_MIG_CONTRATO` | Tabla | Abonos migrados (ISR) |
| `TMP_ABONOS_MIG_CUOTA` | Tabla | Abonos migrados (ISR) |
| `TMP_ABONOS_MIG_DELTA` | Tabla | Abonos migrados (ISR) |
| `TMP_ABONOS_MIG_MOV` | Tabla | Abonos migrados (ISR) |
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

## Borrados

| Objeto | Tipo | Fecha | Modo |
|---|---|---|---|

# Proposal

## Why

El reporte que arma `PROC_COBROS_ACT('2025-12-31', '2024-12-31')` en tepic-prod no coincide con el
archivo de Intelisis `workspace/ISR/ISR INTELSIS AL 31 DIC 2025.xlsx`, que es la fuente de verdad
para el ISR: hay contratos que están en producción y no en el Excel, y al revés. Para corregir el SP
o los datos de producción hace falta un cruce reproducible, que el agente pueda consultar para
analizar cada diferencia y que se pueda volver a correr después de cada corrección hasta que no
queden diferencias. Estrategia acordada en `docs/explorations/isr-intelsis-cruce-cobros-act.md`.

## What Changes

- Se crean en **tepic-prod** objetos descartables con prefijo `TMP_`. Al cerrar el cruce de cantidades no
  se eliminan: pasan al change de comparación de importes (`apt-isr-intelsis-cruce-importes`), que hace el `DROP` final:
  - `TMP_ISR_INTELSIS`: las 40 columnas del Excel tal cual, más la fila de origen y el puente
    resuelto a `MIG_CONTRATO` (carga única).
  - `TMP_COBROS_ACT_RES`: las 55 columnas de salida de `PROC_COBROS_ACT`, regenerable.
  - `TMP_CRUCE_ISR_CORRIDAS` y `TMP_CRUCE_ISR_HIST`: registro de cada regeneración y de las
    diferencias que quedaban en cada una, para ver qué cerró cada corrección.
  - `TMP_REGENERAR_COBROS_ACT`: vuelve a materializar el resultado del SP y guarda la foto de las
    diferencias.
  - `TMP_CRUCE_ISR`: SP de solo lectura que clasifica cada contrato en `AMBOS` / `SOLO_EXCEL` /
    `SOLO_PROD`. Expone todos los datos de diagnóstico (Excel, `MIG_CONTRATO`, `MIG_VENTA`,
    `PROPUESTA`, `CONTRATOS`, crédito y resultado del SP) y marcas de motivo calculadas sobre los
    datos vivos de producción.
  - `TMP_PROC_COBROS_ACT` (agregado durante el ciclo, design D2b): copia de `PROC_COBROS_ACT` con los
    arreglos validados, que usa la regeneración.
- Se agrega un cargador (Python) que transforma el `.xlsx` en lotes de `INSERT` para
  `TMP_ISR_INTELSIS`. Los lotes se generan en `workspace/ISR/carga/` (gitignorado, contiene datos
  personales de clientes).
- Se establece el ciclo iterativo: regenerar → cruzar → el agente analiza las causas → el
  desarrollador corrige datos en producción o el SP → regenerar, hasta que `TMP_CRUCE_ISR` no
  devuelva diferencias. Al cerrar, los `TMP_` se transfieren a `apt-isr-intelsis-cruce-importes` (design D10).
- **Fuera de alcance**: el cruce por renglón (artículo/CFDI), la corrección en sí (cada causa
  encontrada se trata aparte, y si modifica `PROC_COBROS_ACT` va por DESARROLLO + `db-scripts/`), y
  definir si la ventana 2021–2025 se mide por la fecha del Financiamiento (pregunta abierta del
  desarrollador).

## Capabilities

### New Capabilities

- `proc_cobros_act/cruce-isr-intelsis`: conciliación, a nivel contrato, entre el archivo ISR de
  Intelisis y el resultado de `PROC_COBROS_ACT` en tepic-prod, con clasificación, motivos de
  diagnóstico, regeneración iterativa e historial de corridas.

### Modified Capabilities

Ninguna.

## Impact

- **Código/formulario afectado**: ninguno. No se toca ningún formulario de `JK3-ADA/Forms/`, ni
  `PROC_COBROS_ACT` en este change.
- **Tools MCP para el cambio estructural**: ninguna tool `jk3-*` de estructura. Todo pasa por
  `firebird-clientes` con `base: "tepic-prod"`: `execute-query` para el DDL de los `TMP_`, la carga,
  la regeneración y las consultas de análisis.
- **Cambios de BD**: solo en **tepic-prod**: objetos `TMP_` nuevos (4 tablas y 3 procedures, contando
  la copia `TMP_PROC_COBROS_ACT`) y tres correcciones de datos sobre tablas reales (`CONTRATOS`,
  `CREDITOS`, `MIG_CONTRATO`; `sql-prod/correcciones/01` a `03`, cada una con su rollback y su ok). El SQL va en
  `openspec/changes/apt-isr-intelsis-cruce-cobros-act/sql-prod/`, fuera de `db-scripts/`, porque
  esos scripts nunca se aplican en bases de cliente. Cada escritura en tepic-prod requiere el ok
  explícito del desarrollador. No hay cambios en DESARROLLO ni migraciones al repositorio central.
- **Riesgos**: tepic-prod no está protegida como solo lectura en el registro de `firebird-clientes`;
  `TMP_REGENERAR_COBROS_ACT` ejecuta `PROC_COBROS_ACT` completo (pesado) en producción, y conviene
  correrlo en horario de bajo uso. Verificado: no existen objetos `TMP_` con los nombres propuestos.
- **Dependencias nuevas a declarar en `dependencias.json`**: ninguna.
- **Consumidores de `PROC_COBROS_ACT`** (`JKMT_DONDE_SE_USA` en DESARROLLO): ninguno. Este change no
  lo modifica.

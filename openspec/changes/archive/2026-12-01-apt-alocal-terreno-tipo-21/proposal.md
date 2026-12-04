# Proposal

## Why

El contrato 99959 (propuesta 74176, cesión `CEN216`) debería mostrar la parcela JAZMIN-A-15 y ser de tipo
21 TERRENOS Y NICHOS, pero quedó como tipo 19 «SF Cesion Derechos» y sin fila en `CONTRATOS_PARCELAS`. En
Intelisis ese contrato es el artículo `ALOCAL-0002` «CRIPTAS DE 4 GAVETAS TERRENO FOPSI», o sea, el terreno.

La causa está en la carga inicial desde Intelisis: los artículos `LOCAL-*` se migraron como tipo 21 con su
parcela, pero los de la familia `ALOCAL-*` quedaron como servicio (tipo 18 en la venta original y 19 en la
cesión). `ALOCAL-0002` es el único terreno de esa familia, así que esos contratos son terrenos sin parcela.

## What Changes

- **Universo** (medido en tepic-prod el 2026-12-01): los contratos con `ANULADO = 0` y
  `COD_TIPO_CONTRATO <> 21` que cumplen las tres condiciones:
  - su artículo en `MIG_VICSFCONTRATOD` (por `COD_CONTRATO_JK`) es `ALOCAL-0002`;
  - su propuesta tiene una parcela en `PROPUESTA.COD_PARCELA`;
  - esa parcela está en `PARCELA.COD_ESTADO = 44` (VENDIDA A VERIFICAR MIG).

  Son **226 contratos**: 220 de tipo 18 y 6 de tipo 19, uno por propuesta. Entran en cualquier estado del
  contrato, incluidos 20 cancelados.
- **Corrección por contrato:**
  - `CONTRATOS.COD_TIPO_CONTRATO` pasa a 21;
  - se inserta su fila en `CONTRATOS_PARCELAS` con la parcela de la propuesta, aplicando la misma regla que
    usó la carga inicial para los tipo 21 bien migrados (ver design).
- **Rollback:** antes de corregir se guarda una foto del universo, con el tipo anterior de cada contrato.
  Con ella se arma el script inverso.

Fuera de alcance:
- las 60 propuestas sobre parcelas en estado 44 que solo tienen un contrato de construcción (`ALOCAL-0001`),
  sin contrato de terreno;
- las 33 propuestas que ya tienen un contrato tipo 21;
- los contratos `ALOCAL-0002` sobre parcelas en otros estados;
- cambiar el estado 44 de las parcelas.

## Capabilities

### New Capabilities

Ninguna. Es una corrección de datos puntual, sin cambios de comportamiento del sistema
(`skip_specs: true`).

### Modified Capabilities

Ninguna.

## Impact

- **Formularios:** ninguno se modifica. Los formularios que muestran la parcela del contrato a partir de
  `CONTRATOS_PARCELAS` empiezan a mostrarla en estos 226 contratos.
- **Tools MCP de estructura:** no aplica.
- **Base de datos:** sin cambios de esquema. Es DML (`UPDATE CONTRATOS` + `INSERT CONTRATOS_PARCELAS`) en
  **tepic-prod**, por `firebird-clientes` y con ok puntual del desarrollador, después de probarlo en
  tepic-test. Los scripts están en `db-scripts/TEPIC_ALOCAL_TERRENO_T21/otras-bases/` y quedan fuera del
  flujo `pendientes/` → `aplicados/`, que solo aplica en DESARROLLO.
- **Triggers:** en `CONTRATOS` solo hay triggers de inserción. En `CONTRATOS_PARCELAS`,
  `TR_CONTRATOS_PARCELAS_BI` actúa en el update, así que un insert no lo dispara.
- **Reportes y contabilidad:** `PROC_COBROS_ACT` (cruce ISR) y los listados que filtran por tipo de
  contrato van a clasificar estos 226 contratos como terreno (21) y ya no como servicio (18/19). Hay que
  avisar a contabilidad antes de aplicar. No se regeneran asientos ni comprobantes.
- **Objetos existentes modificados (SP, webservice, browser, reporte):** ninguno.
- **Dependencias nuevas:** ninguna.
